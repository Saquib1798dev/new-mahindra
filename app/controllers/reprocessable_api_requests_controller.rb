class ReprocessableApiRequestsController < DesktopController

  before_action :only => [:show, :index] {|c| c.authorize_filter(:manage_reprocessable_api_requests) }

  def index
    render layout: "application_react"
  end

  def show
    @id = params[:id]
    render layout: "application_react"
  end

 end
    
