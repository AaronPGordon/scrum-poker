class RoomChannel < ApplicationCable::Channel
  def subscribed
    @room = Room.find_by(join_code: params[:join_code])
    return reject if @room.nil?

    stream_for @room

    # Send initial state to the new participant
    transmit({
      type: 'room_state',
      ticket: @room.current_ticket,
      estimates_revealed: @room.estimates_revealed,
      tickets_history: @room.tickets_history || []
    })

    # Notify others of new participant
    broadcast_to @room, {
      type: 'participant_joined',
      participant: connection.session_id.to_s
    }
  end

  def unsubscribed
    return if @room.nil?
    
    broadcast_to @room, {
      type: 'participant_left',
      participant: connection.session_id.to_s
    }
  end

  def update_ticket(data)
    return if @room.nil?
    
    # Initialize history if it doesn't exist
    @room.tickets_history ||= []

    # If there's a current ticket with a final estimate, move it to history
    if @room.current_ticket.present? && @room.current_ticket['final_estimate'].present?
      @room.tickets_history.unshift(@room.current_ticket)
    end

    # Update the room with new ticket and history
    @room.update!(
      current_ticket: data['ticket'].merge('final_estimate' => nil),
      estimates_revealed: false,
      tickets_history: @room.tickets_history
    )

    # Broadcast the complete state
    broadcast_to @room, {
      type: 'ticket_updated',
      ticket: @room.current_ticket,
      estimates_revealed: false,
      tickets_history: @room.tickets_history
    }
  end

  def toggle_reveal(data)
    return if @room.nil?
    
    @room.update!(estimates_revealed: data['revealed'])
    broadcast_to @room, {
      type: 'estimates_toggled',
      revealed: @room.estimates_revealed
    }
  end

  def submit_estimate(data)
    return if @room.nil?
    
    broadcast_to @room, {
      type: 'estimate_submitted',
      participant: connection.session_id.to_s,
      value: data['value'],
      revealed: @room.estimates_revealed
    }
  end

  def set_final_estimate(data)
    return if @room.nil?
    
    current_ticket = @room.current_ticket || {}
    current_ticket['final_estimate'] = data['value']
    
    @room.update!(current_ticket: current_ticket)
    # Ensure we have the latest room state
    @room.reload
    
    broadcast_to @room, {
      type: 'ticket_updated',
      ticket: current_ticket,
      tickets_history: @room.tickets_history || []
    }
  end
end