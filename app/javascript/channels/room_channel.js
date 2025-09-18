import consumer from "./consumer"

export function connectToRoom(joinCode, {
  onParticipantJoined,
  onParticipantLeft,
  onTicketUpdated,
  onEstimatesToggled,
  onEstimateSubmitted
}) {
  return consumer.subscriptions.create(
    { 
      channel: "RoomChannel",
      join_code: joinCode
    },
    {
      connected() {
        console.log("Connected to room:", joinCode)
      },

      disconnected() {
        console.log("Disconnected from room:", joinCode)
      },

      received(data) {
        console.log('Received message:', data)
        switch (data.type) {
          case 'room_state':
            console.log('Received room state:', data)
            onTicketUpdated?.({
              ticket: data.ticket,
              tickets_history: data.tickets_history
            })
            onEstimatesToggled?.(data.estimates_revealed)
            break
          case 'participant_joined':
            onParticipantJoined?.(data.participant)
            break
          case 'participant_left':
            onParticipantLeft?.(data.participant)
            break
          case 'ticket_updated':
            onTicketUpdated?.({
              ticket: data.ticket,
              tickets_history: data.tickets_history
            })
            break
          case 'estimates_toggled':
            onEstimatesToggled?.(data.revealed)
            break
          case 'estimate_submitted':
            onEstimateSubmitted?.(data.participant, data.value, data.revealed)
            break
        }
      },

      updateTicket(ticket) {
        this.perform('update_ticket', { ticket })
      },

      toggleReveal(revealed) {
        this.perform('toggle_reveal', { revealed })
      },

      submitEstimate(value) {
        this.perform('submit_estimate', { value })
      },

      setFinalEstimate(value) {
        this.perform('set_final_estimate', { value })
      }
    }
  )
}