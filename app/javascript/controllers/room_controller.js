import { Controller } from "@hotwired/stimulus"
import { connectToRoom } from "../channels/room_channel"

export default class extends Controller {
  static targets = [
    "ticketDisplay",
    "ticketContent",
    "ticketModal",
    "searchResults",
    "ticketTitle",
    "ticketLink",
    "estimateButtons",
      "participants",
      "revealBtn",
      "ticketHistory",
      "finalEstimate"
  ]

  static values = {
    joinCode: String,
    roomId: { type: String, default: '' }
  }

  connect() {
    console.log("Room controller connected!", {
      joinCode: this.joinCodeValue,
      roomId: this.roomIdValue
    })
    this.estimates = new Map()
    
    // Initialize room connection
    this.subscription = connectToRoom(this.joinCodeValue, {
      onParticipantJoined: this.handleParticipantJoined.bind(this),
      onParticipantLeft: this.handleParticipantLeft.bind(this),
      onTicketUpdated: this.handleTicketUpdated.bind(this),
      onEstimatesToggled: this.handleEstimatesToggled.bind(this),
      onEstimateSubmitted: this.handleEstimateSubmitted.bind(this)
    })
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  // Ticket Management
  showTicketForm(event) {
    event.preventDefault()
    console.log("Opening ticket form modal")
    this.ticketModalTarget.classList.remove('hidden')
    // Focus the title input
    this.ticketModalTarget.querySelector('input[name="title"]').focus()
  }

  hideTicketForm(event) {
    event.preventDefault()
    this.ticketModalTarget.classList.add('hidden')
    this.resetTicketForm()
  }

  resetTicketForm() {
    this.ticketTitleTarget.value = ''
    this.ticketLinkTarget.value = ''
    this.searchResultsTarget.innerHTML = ''
    this.searchResultsTarget.classList.add('hidden')
  }

  async searchTickets(event) {
    const query = event.target.value.trim()
    
    if (query.length < 2) {
      this.searchResultsTarget.innerHTML = ''
      this.searchResultsTarget.classList.add('hidden')
      return
    }

    try {
      const response = await fetch(`/rooms/search_tickets?query=${encodeURIComponent(query)}`, {
        headers: {
          'X-CSRF-Token': document.querySelector('meta[name="csrf-token"]').content
        }
      })
      if (!response.ok) throw new Error('Search failed')
      
      const issues = await response.json()
      
      if (issues.length === 0) {
        this.searchResultsTarget.innerHTML = '<div class="px-4 py-2 text-sm text-gray-700">No tickets found</div>'
      } else {
        this.searchResultsTarget.innerHTML = issues.map(issue => `
          <div class="ticket-result cursor-pointer px-4 py-2 hover:bg-gray-100" 
               data-action="click->room#selectTicket"
               data-key="${issue.key}"
               data-summary="${issue.summary}"
               data-url="${issue.url}">
            <div class="font-medium">${issue.key}</div>
            <div class="text-sm text-gray-600">${issue.summary}</div>
          </div>
        `).join('')
      }
      
      this.searchResultsTarget.classList.remove('hidden')
    } catch (error) {
      console.error('Error searching tickets:', error)
      this.searchResultsTarget.innerHTML = '<div class="px-4 py-2 text-sm text-red-600">Error searching tickets</div>'
    }
  }

  selectTicket(event) {
    const ticketElement = event.target.closest('.ticket-result')
    const key = ticketElement.dataset.key
    const summary = ticketElement.dataset.summary
    const url = ticketElement.dataset.url
    
    this.ticketTitleTarget.value = `${key}: ${summary}`
    this.ticketLinkTarget.value = url
    
    this.searchResultsTarget.classList.add('hidden')
  }

  submitTicket(event) {
    event.preventDefault()
    const formData = new FormData(event.target)
    
    const ticket = {
      title: formData.get('title'),
      jira_link: formData.get('jiraLink')
    }

    this.subscription.updateTicket(ticket)
    this.hideTicketForm(event)
    event.target.reset()
  }

  // Estimation
  submitEstimate(event) {
    event.preventDefault()
    const value = parseInt(event.currentTarget.dataset.point)
    this.subscription.submitEstimate(value)
    
    // Update UI to show selected estimate
    this.estimateButtonsTarget.querySelectorAll('button').forEach(btn => {
      btn.classList.remove('bg-indigo-600', 'text-white')
      if (parseInt(btn.dataset.point) === value) {
        btn.classList.add('bg-indigo-600', 'text-white')
      }
    })
  }

  toggleReveal(event) {
    event.preventDefault()
    const isRevealed = this.revealBtnTarget.textContent.includes('Hide')
    this.subscription.toggleReveal(!isRevealed)
  }

  showFinalEstimateModal(event) {
    event.preventDefault()
    const modal = document.querySelector('[data-room-target="finalEstimateModal"]')
    modal.classList.remove('hidden')
  }

  hideFinalEstimateModal(event) {
    event.preventDefault()
    const modal = document.querySelector('[data-room-target="finalEstimateModal"]')
    modal.classList.add('hidden')
  }

  setFinalEstimate(event) {
    event.preventDefault()
    const value = parseInt(event.currentTarget.dataset.point)
    
    // First update the final estimate in the room
    this.subscription.setFinalEstimate(value)
    
    // Then update the story points in Jira
    const roomId = this.roomIdValue;
    console.log('Updating story points for room:', roomId);
    
    if (!roomId) {
      console.error('No room ID available');
      alert('Error: Could not update story points - room ID not found');
      return;
    }
    
    fetch(`/rooms/${roomId}/update_story_points`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': document.querySelector('meta[name="csrf-token"]').content
      },
      body: JSON.stringify({ points: value })
    })
    .then(response => {
      if (!response.ok) {
        throw new Error('Failed to update story points in Jira')
      }
      console.log('Successfully updated story points in Jira')
    })
    .catch(error => {
      console.error('Error updating story points:', error)
      alert('Failed to update story points in Jira. Please try again or check your connection.')
    })

    this.hideFinalEstimateModal(event)
  }

  // WebSocket Handlers
  handleParticipantJoined(participantId) {
    console.log("Participant joined:", participantId)
    const participantElement = document.createElement('div')
    participantElement.id = `participant-${participantId}`
    participantElement.className = 'flex justify-between items-center p-3 border rounded'
    console.log('Participant joined with ID:', participantId, 'type:', typeof participantId, 'window.sessionId:', window.sessionId);
    participantElement.innerHTML = `
      <div class="flex items-center justify-between w-full">
        <span class="text-gray-900 font-medium">${String(participantId) === window.sessionId ? 'You' : 'Participant'}</span>
        <span class="estimate-value px-4 py-2 bg-gray-100 rounded-lg font-bold text-lg">-</span>
      </div>
    `
    this.participantsTarget.appendChild(participantElement)
  }

  handleParticipantLeft(participantId) {
    console.log("Participant left:", participantId)
    const element = document.getElementById(`participant-${participantId}`)
    if (element) {
      element.remove()
    }
    this.estimates.delete(participantId)
  }

  handleTicketUpdated(data) {
    console.log("Ticket updated:", data)
    if (!data) return
    
    // Handle both direct ticket updates and wrapped ticket data
    const ticket = data.ticket || data
    const tickets_history = data.tickets_history

    console.log("Processing update with ticket:", ticket, "and history:", tickets_history)
    
    // Reset estimates
    this.estimates.clear()
    this.updateEstimatesDisplay(false)
    
    // Reset estimate buttons
    this.estimateButtonsTarget.querySelectorAll('button').forEach(btn => {
      btn.classList.remove('bg-indigo-600', 'text-white')
    })

    // Update ticket display
    this.ticketContentTarget.innerHTML = ticket?.title ? `
      <h3 class="font-medium text-lg">${ticket.title}</h3>
      <a href="${ticket.jira_link}" target="_blank" class="text-indigo-600 hover:text-indigo-800">
        View in Jira →
      </a>
    ` : '<p class="text-gray-500 text-center py-8">No ticket selected</p>'

    // Update final estimate display
    this.finalEstimateTarget.textContent = ticket?.final_estimate ? `Final: ${ticket.final_estimate}` : ''

    // Always update history if it's provided
    if (Array.isArray(tickets_history)) {
      console.log("Updating history with:", tickets_history)
      this.updateTicketHistory(tickets_history)
    }
  }

  handleEstimatesToggled(revealed) {
    console.log("Estimates toggled:", revealed)
    this.revealBtnTarget.textContent = revealed ? 'Hide Estimates' : 'Reveal Estimates'
    this.updateEstimatesDisplay(revealed)
  }

  handleEstimateSubmitted(participantId, value, revealed) {
    console.log("Estimate submitted:", participantId, value, revealed)
    this.estimates.set(participantId, value)
    this.updateEstimatesDisplay(revealed)
  }

  // Helper Methods
  updateTicketHistory(history) {
    console.log("Updating ticket history:", history)
    this.ticketHistoryTarget.innerHTML = history?.length > 0 
      ? history.map(ticket => `
          <div class="p-4 border rounded-lg hover:border-indigo-500 transition-colors">
            <div class="flex justify-between items-center">
              <div>
                <h3 class="font-medium">${ticket.title}</h3>
                <a href="${ticket.jira_link}" target="_blank" class="text-sm text-indigo-600 hover:text-indigo-800 inline-flex items-center">
                  View in Jira 
                  <svg class="w-4 h-4 ml-1" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M10 6H6a2 2 0 00-2 2v10a2 2 0 002 2h10a2 2 0 002-2v-4M14 4h6m0 0v6m0-6L10 14" />
                  </svg>
                </a>
              </div>
              <span class="text-lg font-bold bg-gray-100 px-3 py-1 rounded-full">Points: ${ticket.final_estimate}</span>
            </div>
          </div>
        `).join('')
      : '<p class="text-gray-500 text-center py-4">No previous tickets</p>'
  }

  updateEstimatesDisplay(revealed) {
    console.log('Updating estimates display:', { revealed, estimates: this.estimates })
    this.participantsTarget.querySelectorAll('.estimate-value').forEach(element => {
      const participantId = element.closest('[id^="participant-"]').id.replace('participant-', '')
      const estimate = this.estimates.get(participantId)
      console.log('Participant estimate:', { participantId, estimate })
      
      if (!estimate) {
        element.textContent = '-'
      } else if (revealed) {
        element.textContent = estimate
      } else {
        element.textContent = '🎲'
      }
    })
  }
}