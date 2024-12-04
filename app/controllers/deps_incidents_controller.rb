class DepsIncidentsController < ApplicationController
   before_action :login_required
   before_action :only => [:dashboard, :request_cof, :assign_user, :update_assign_user, :close_deps_form, :close_deps, :get_package_labels, :split_deps_form, :split_deps, :show, :unload_deps_form, :unload_deps, :print_cof, :search] {|c| c.authorize_filter([:manage_deps]) }
   before_action :get_deps_incident  ,:except => [:dashboard, :search]
  
  def dashboard
    facility_ids = current_user.has_privilege?(:search_consignment_across_facilities) ?
                     current_company.facility_ids :
                     current_user.facility_ids
    deps_incidents = DepsIncident.where(status: [DepsIncident::STATUS_OPEN, DepsIncident::STATUS_IN_PROGRESS ])
    @deps_incidents = deps_incidents.where(facility_id: facility_ids).order('created_at DESC').paginate :page => params[:page], :per_page => 15
  end

  def show

  end

  def request_cof
  	if @deps_incident.update_attributes!(cof_requested: true)
      flash[:notice] = "COF Requested successfully"
    end
      redirect_to_referer_or_default dashboard_deps_incidents_path
  end

  def print_cof
    print_template_name = "cof_print"
    render_print(print_template_name, @deps_incident.print_cof_xml, [@deps_incident.lr.service_provider_id].compact, @deps_incident.lr.provided_service_name)
  end 

  def print_labels
    begin
      DepsIncident.transaction do
        @deps_incident.generate_barcode_for_labels
        print_template_name = "deps_labels_print"
        render_print(print_template_name, @deps_incident.deps_labels_print_xml)
      end
    rescue Exception => e
        flash[:error] = e.to_s
        redirect_to :back
    end
  end

  def assign_user
  	render_facebox_block
  end

  def update_assign_user
  	if !params[:deps_incident][:assigned_user_id].nil? && @deps_incident.update_attributes!(assigned_user_id: params[:deps_incident][:assigned_user_id])
      flash[:notice] = "User assigned to the DEPS Incidents"
    else
      flash[:error] = "Please Select user"
    end
      redirect_to_referer_or_default dashboard_deps_incidents_path
  end

  def close_deps_form
  	render_facebox_block
  end

  def close_deps
    if @deps_incident.close_with_error_handling(params[:deps_incident], params[:current_location_facility_id])
       flash[:notice] = "DEPS Incident closed successfully"
    else
      flash[:error] = @deps_incident.errors.present? ? @deps_incident.errors.full_messages.join(",") : "Failed to close the DEPS."
    end
    redirect_to_referer_or_default dashboard_deps_incidents_path
  end

  def get_package_labels
    render_facebox_block
  end 

  def unload_deps_form
   render_facebox_block
  end

  def unload_deps
    begin
      DepsIncident.transaction do
        if (@deps_incident.can_resolve_by_unload?) && @deps_incident.add_lr_and_unload_lr_from_trip(@deps_incident.lr)
          if params["close_deps"].present?
            @deps_incident.close_with_error_handling(closed_date: Time.now, status: DepsIncident::STATUS_CLOSED, reason_for_closing: params["deps"]["reason_for_closing"].presence)
            @deps_incident.update_attributes!(closing_notes: params["closing_notes_deps"]) if params["closing_notes_deps"].present?
            @deps_incident.lr.close_deps_general_event(@deps_incident, current_user) if @deps_incident.lr.present?
          else
            @deps_incident.update_attributes!(status: DepsIncident::STATUS_IN_PROGRESS)
          end
          flash[:notice] = 'Successfully resolved the DEPS by Unload'
          redirect_to params[:return_url].presence ||  dashboard_deps_incidents_path
        else 
          flash[:error] = 'Failed to Unload'
          redirect_to_referer_or_default dashboard_deps_incidents_path
        end
      end
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        redirect_to_referer_or_default dashboard_deps_incidents_path
      end

  end

  def split_deps_form
    @child_lrs = @deps_incident.lr.child_lrs
    @child_lrs = @deps_incident.lr.parent_lr.child_lrs if @child_lrs.blank? && @deps_incident.lr.parent_lr.present? 
  end

  def split_deps
    if @deps_incident.lr.display_package_items.present? && !params["label"].nil?
        params["child_one"] = params["child_one"].keys.map{|_id| {_id => params["label"].values.select{|r| r}.first.values.first.count}}.first 
        params["label"].keys.sort.each { |k| params["label"][k] = params["label"].delete k }
    end
    begin
      Lr.transaction do
        if (@deps_incident.can_resolve_by_split? || @deps_incident.can_resolve_by_split_and_unload?) && @deps_incident.lr.split_and_create_child_lrs(params["child_one"], params["loc"], params["wt"], params["vol_wt"],params["label"], params["close_type"], current_user)
          if params["close_deps"].present?
            @deps_incident.close_with_error_handling(closed_date: Time.now, status: DepsIncident::STATUS_CLOSED, reason_for_closing: params["deps"]["reason_for_closing"].presence)
            @deps_incident.lr.close_deps_general_event(@deps_incident, current_user) 
          else
            @deps_incident.update_attributes!(status: DepsIncident::STATUS_IN_PROGRESS)
          end
          @deps_incident.update_attributes!(closing_notes: params["closing_notes_deps"]) if params["closing_notes_deps"].present?
          if @deps_incident.is_excess?
            split_lr = Lr.find_by_number(params["child_lr2_num"])
            @deps_incident.add_lr_and_unload_lr_from_trip(split_lr)
          end
          flash[:notice] = 'Successfully split the LR'
          redirect_to params[:return_url].presence ||  dashboard_deps_incidents_path
        else 
          flash[:error] = 'Failed to split LR'
          redirect_to_referer_or_default dashboard_deps_incidents_path
        end
      end
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
        @closing_notes = params[:closing_notes_deps].presence
        render action: "split_deps_form"
        # redirect_to_referer_or_default dashboard_deps_incidents_path(:closing_notes => params[:close_notes_deps].presence)
      end
  end

  def search
    @display_query = params[:q]
    if @display_query.present? 
        search = ActsAsXapian::Search.new([DepsIncident], @display_query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
        deps_incidents = search.results.collect { |r| r[:model] }.compact
        @deps_incidents = deps_incidents.paginate :page => params[:page], :per_page => 15
    end
    @deps_incidents = [] if @deps_incidents.nil?
    render action: 'dashboard'
  end

  private

  def get_deps_incident
  	@deps_incident = DepsIncident.find_by_id(params[:id])
    unless @deps_incident
      flash[:notice] = "Sorry, no such DEPS Incident found"
      redirect_to_referer_or_default dashboard_deps_incidents_path
    end
  end 
end
