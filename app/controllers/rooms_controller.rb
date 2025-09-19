class RoomsController < ApplicationController
  before_action :set_room, only: [:show, :update, :close, :update_story_points]
  # Only skip Jira auth for the OAuth process and search
  skip_before_action :require_jira_auth, only: []
  protect_from_forgery except: :search_tickets
  
  def index
    @rooms = Room.active.where(host_id: session.id.to_s)
  end

  def show
    return redirect_to root_path, alert: 'Room not found' if @room.nil?
    return redirect_to root_path, alert: 'Room is closed' if @room.status == 'closed'
  end

  def new
    @room = Room.new
  end

  def create
    @room = Room.new(room_params.merge(host_id: session.id.to_s))

    if @room.save
      redirect_to @room, notice: 'Room was successfully created.'
    else
      render :new
    end
  end

  def update
    return head :forbidden unless @room.host_id == session.id.to_s

    if @room.update(room_params)
      head :ok
    else
      render json: @room.errors, status: :unprocessable_content
    end
  end

  def close
    return head :forbidden unless @room.host_id == session.id.to_s
    
    if @room.update(status: 'closed')
      redirect_to rooms_path, notice: 'Room was successfully closed.'
    else
      redirect_to @room, alert: 'Unable to close room.'
    end
  end

  def join
    @room = Room.active.find_by(join_code: params[:join_code])
    
    if @room
      redirect_to @room
    else
      redirect_to root_path, alert: 'Invalid room code or room is closed'
    end
  end

  def update_story_points
    return head :forbidden unless @room.host_id == session.id.to_s
    return head :unprocessable_content unless current_user&.jira_connection

    jira_service = JiraService.new(current_user.jira_connection)
    
    # Extract the Jira key from the ticket's jira_link
    return head :unprocessable_content unless @room.current_ticket&.dig('jira_link')
    jira_key = @room.current_ticket['jira_link'].split('/').last

    if jira_service.update_story_points(jira_key, params[:points])
      head :ok
    else
      head :unprocessable_content
    end
  rescue => e
    Rails.logger.error "Failed to update story points: #{e.message}"
    head :unprocessable_content
  end

  def search_tickets
    return head :unprocessable_content unless current_user&.jira_connection
    return head :bad_request if params[:query].blank?

    jira_service = JiraService.new(current_user.jira_connection)
    issues = jira_service.search_issues(params[:query])
    
    render json: issues
  rescue => e
    Rails.logger.error "Failed to search tickets: #{e.message}"
    head :unprocessable_content
  end

  private

  def set_room
    @room = Room.find_by(id: params[:id])
  end

  def room_params
    params.require(:room).permit(:name)
  end
end