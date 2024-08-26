class MarketVehicleAuthsController < ApplicationController
  before_action :login_required
  before_action :get_procurement_request_and_response_from_id,  :only   => [:new, :create]

  before_action :except => [:approve_form, :reject_form, :approve_or_reject, :dashboard] {|c| c.authorize_filter([:can_manage_market_vehicle_approval]) }
  before_action :only => [:dashboard, :approve_form, :reject_form, :approve_or_reject] {|c| c.authorize_filter([:can_approve_market_vehicle]) }

  
  def index
    if has_privilege?(:can_approve_market_vehicle)
       redirect_to dashboard_market_vehicle_auths_path
    elsif has_privilege?(:can_manage_market_vehicle_approval)
       redirect_to requested_market_vehicle_auths_path
    end
  end

  def search
    @display_query = params[:q]
    if @display_query.present? 
        search = ActsAsXapian::Search.new([MarketVehicleAuth], @display_query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
        mva = search.results.collect { |r| r[:model] }.compact
        @mva = mva.paginate :page => params[:page], :per_page => 15
    end
    @mva = [] if @mva.nil?
    render 'dashboard'
  end
  
  def dashboard
    @tasks = get_market_vehicle_tasks("pending")

    mva = @tasks.reject(&:closed?).map(&:trackable).select{|a| a.status == MarketVehicleAuth::SENT_FOR_APPROVAL  && a.creator_id != current_user.id }
    @mva = mva.sort_by(&:created_at).uniq.paginate :page => params[:page], :per_page => 15
  end

  def rejected
    @tasks = get_market_vehicle_tasks
    
    mva = @tasks.includes(:trackable).select{|a| a.trackable.status == MarketVehicleAuth::REJECTED}.map(&:trackable)
    @mva = mva.sort_by(&:created_at).uniq.paginate :page => params[:page], :per_page => 15

    render 'dashboard'     
  end 

  def requested
    @tasks = get_market_vehicle_tasks("requested")

    mva = @tasks.includes(:trackable).select{|a| a.trackable.status == MarketVehicleAuth::SENT_FOR_APPROVAL && ((a.trackable.creator_id == current_user.id) || (a.trackable.approved_by.to_i == current_user.id) ) if a.trackable.present?}.map(&:trackable)
    @mva = mva.sort_by(&:created_at).uniq.paginate :page => params[:page], :per_page => 15

    render "dashboard"
  end

  def approved
    @tasks = get_market_vehicle_tasks
    mva = @tasks.includes(:trackable).select{|a| a.trackable.status == MarketVehicleAuth::APPROVED if a.trackable.present?}.map(&:trackable)
    @mva = mva.sort_by(&:created_at).uniq.paginate :page => params[:page], :per_page => 15

    render "dashboard"
  end

  def canceled
    @tasks = get_market_vehicle_tasks

    mva = @tasks.includes(:trackable).select{|a| a.trackable.status == MarketVehicleAuth::CANCELED}.map(&:trackable)
    @mva = mva.sort_by(&:created_at).uniq.paginate :page => params[:page], :per_page => 15
    
    render "dashboard"
  end

  def cancel
    @mva = current_user.find_market_vehicle_auth(params[:id])
    
    begin
      @mva.update_attributes!(status: MarketVehicleAuth::CANCELED)
      flash[:success] = "Market Vehicle Authorization Canceled"
      redirect_to dashboard_market_vehicle_auths_path
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      redirect_to dashboard_market_vehicle_auths_path
    end  
  end

  def approve_form
    @mva = current_user.find_market_vehicle_auth(params[:id])
    @pr = @mva.request

    @recent_procurements = @mva.fetch_recent_procurements

    render_facebox_block
  end 

  def reject_form
    @mva = current_user.find_market_vehicle_auth(params[:id])
    @pr = @mva.request

    render_facebox_block
  end

  def approve_or_reject
    @mva = current_user.find_market_vehicle_auth(params[:id])

    begin
      MarketVehicleAuth.transaction do
        if params[:type] != "approve"
          flash[:error] = "Please select Market Vehicle Reject ReasonCode" unless params[:market_vehicle_auth][:reject_reason_code_id].present?
        end
        if flash[:error] == nil
           @mva.update_status_and_tasks(params[:type], params[:market_vehicle_auth], params[:second_task], current_user, params[:task_id])
           flash[:success] = "Market Vehicle Approved/Rejected"
        end
        path = case params["url_base"]
        when "Sent" then outbox_task_dashboards_path
        when "assigned" then assigned_tasks_task_dashboards_path
        when "inbox" then inbox_task_dashboards_path
        else
          dashboard_market_vehicle_auths_path
        end
        redirect_to path
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      path = case params["url_base"]
        when "Sent" then outbox_task_dashboards_path
        when "assigned" then assigned_tasks_task_dashboards_path
        when "inbox" then inbox_task_dashboards_path
        else
          dashboard_market_vehicle_auths_path
        end
        redirect_to path
    end
  end

  def new
  	@market_vehicle_authorization = MarketVehicleAuth.new
  	render_facebox_block
  end

  def create
    begin
      @market_vehicle_authorization = @pr.market_vehicle_auths.build(params[:market_vehicle_auth])
      @pr.is_booked = true

      @market_vehicle_authorization.status = MarketVehicleAuth::SENT_FOR_APPROVAL
      @market_vehicle_authorization.response_id = @response.try(&:id)
      
      if @market_vehicle_authorization.save!     
         transporter = params[:market_vehicle_auth][:transporter_id].presence
         @response = @pr.book_response_now(ServiceProvider.find_by_id(transporter)) if !@response.present? && transporter.present?       
         @market_vehicle_authorization.update_attributes!(response_id: @response.try(&:id))
      end
      
      @pr.save!
      @event = @pr.create_market_vehicle_request_event(current_user)
      raise ShipxException.new("No task rule exists to request a market vehicle.", @market_vehicle_authorization) unless @event.eligible_task_rules.present?
      if @response.present? 
         @response.is_booked = true 
         @response.save!
      end
        #@market_vehicle_authorization.create_ct_tasks(current_user, MarketVehicleAuth::ACTIVITYTYPE_FIRST_LEVEL)
        flash[:success] = "Requested for Approval"

        if @pr.requestable.is_a?(Manifest)
           redirect_to manifest_path(@pr.requestable)
        elsif @pr.is_a?(Quote)
           redirect_to pickup_request_path(@pr)
        end
    rescue Exception => e
        flash[:error] = "#{e.to_s}"
        @market_vehicle_authorization.delete
        @event.delete if @event.present?
        if @pr.requestable.is_a?(Manifest)
           redirect_to manifest_path(@pr.requestable)
        elsif @pr.is_a?(Quote)
           redirect_to pickup_request_path(@pr)
        end
    end
  end
  
  def edit
    @mva = MarketVehicleAuth.find_by_id(params[:id])
    render_facebox_block
  end

  def update
    begin
      @mva = MarketVehicleAuth.find_by_id(params[:id])
      old_charge = @mva.freight_charge
      @mva.update_attributes!(freight_charge: params[:market_vehicle_auth][:freight_charge], advance_hire_percentage: params[:market_vehicle_auth][:advance_hire_percentage]) 
      new_charge = @mva.freight_charge
      @mva.create_update_event(old_charge, new_charge, current_user)
      flash[:success] = "Successfully updated the Market Vehicle Request"
    rescue Exception => e
        flash[:error] = "#{e.to_s}"
    end
    redirect_to :back
  end

  private

  def get_procurement_request_and_response_from_id
    @pr = current_user.find_request(params[:request_id]) if params[:request_id].present?
    @manifest = Manifest.find_by_id_and_service_provider_id(params[:manifest_id], current_user.company.id) if params[:manifest_id].present?

    if @pr.present? && !@pr.procurement_request?
       @pr = @pr&.procurement_requests&.last.presence || create_procurement_request(@pr)
    elsif @manifest.present?
       @pr = @manifest.procurement_request if @manifest.procurement_request.present?
       @pr = create_procurement_request(@manifest) unless @pr.present?
    end

  	@response = @pr.responses.find_by_id(params[:response_id])
  end

  def create_procurement_request(requestable)
    @pr = requestable.build_new_procurement_request 

    @pr.current_user = current_user
    @pr.status = Quote::PROCESSED
    @pr.can_request_create_responses = false
    @pr.save!
    
    return @pr
  end

  def get_market_vehicle_tasks(type=nil)
    facilities_ids = current_user.subscribed_facility_ids

    if type == "pending" && current_user.has_privilege?(:can_approve_market_vehicle) && MarketVehicleAuth.check_approve_task_type?(current_user) 
       @tasks = Ct::Task.fetch_market_vehicle_tasks_for_facilities(facilities_ids, current_user)
    else
       @tasks = Ct::Task.fetch_market_vehicle_tasks_for_facilities(facilities_ids, current_user, false)
    end
  end


end
