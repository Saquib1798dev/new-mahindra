class Mobile2::DepsIncidentsController < Mobile2::Mobile2Controller
  layout 'mobile2'
  before_action :login_required
  before_action :get_manifest, only: [:create_deps_from_manifest_unload, :create_manifest_deps_packages_from_manifest_unload, :confirm_deps, :get_lr_numbers_for_excess]
  before_action :only => [:record_excess_deps_trip_form, :scan_excess_package_labels, :record_excess, :get_package_info, :create_deps_from_manifest_unload, :create_manifest_deps_packages_from_manifest_unload, :get_lr_numbers_for_excess] {|c| c.authorize_filter([:manage_deps]) }

def record_excess_deps_trip_form

end

def scan_excess_package_labels
  if params["toggler_type"].downcase == "trip"
    params[:trip_number] = params[:number]
    get_manifest
    get_packages
    if @manifest.nil? && params[:number].present?
     flash[:warning] = "Please enter Valid Trip Number!" 
     render "record_excess_deps_trip_form"
    end
  else
    get_lr
    get_packages
    if @lr.nil? && params[:number].present?
     flash[:warning] = "Please enter Valid LR Number!" 
     render "record_excess_deps_trip_form"
    end
  end
end

def get_package_info
  @lr = Lr.fetch_by_package_label(params[:package_label], current_user.company_id, false )
  if !@lr.nil?
    render json: {manifest_id: @lr.active_manifest.try(&:id), manifest_number: @lr.active_manifest.try(&:number), lr_id: @lr.id, lr_number: @lr.number, total_packages: @lr.lr_contents.sum(&:units), current_location: @lr.current_location_facility.try(:full_name)}
  else
    render json: false
  end 
end

def record_excess
  deps_incident_attrs = deps_incident_attrs(params)
  if current_user.facility.build_deps_incidents_with_attrs(deps_incident_attrs, params[:units], params[:un_known_package_labels], params[:package_labels], params[:deps_images], current_user)
      flash[:success] = "DEPS Incident created."
  else
      flash[:warning] = current_user.facility.errors.present? ? current_user.facility.errors.full_messages.join(",") : "Failed to create DEPS Incident."
  end
    render "record_excess_deps_trip_form"
end

def create_deps_from_manifest_unload
  pkg_lbls = params[:package_labels].present? ? params[:package_labels] : []
  ex_knwn_pkg_lbls = params[:ex_known_package_labels].present? ? JSON.parse(params[:ex_known_package_labels]) : []
  params[:package_labels] = pkg_lbls + ex_knwn_pkg_lbls
  deps_incident_attrs = deps_incident_attrs_from_unload(params, @manifest.presence)
  unloading_facility =   @manifest.try(&:visible_planned_stops).try(&:first).try(&:facility).presence || @manifest.try(&:final_destination_facility).presence || current_user.facility

  damaged_package_labels = params[:damaged_package_labels].present? ? JSON.parse(params[:damaged_package_labels]) : []
  un_known_package_labels = params[:un_known_package_labels].present? ? JSON.parse(params[:un_known_package_labels]) : []
  begin
    unloading_facility.build_deps_incidents_from_unload_manifest(deps_incident_attrs, params[:units], un_known_package_labels, params[:package_labels], damaged_package_labels, params[:deps_images], params[:trip_scan_complete], current_user)
    flash[:success] = "DEPS Incident created."
    render json: { success: "Successfully DEPS Incident Created!" }.as_json
  rescue Exception => e
    render json: { error: e.message.presence || "Error in creating DEPS!" }.as_json
  end
end 

def create_manifest_deps_packages_from_manifest_unload
  pkg_lbls = params[:package_labels].present? ? params[:package_labels] : []
  ex_knwn_pkg_lbls = params[:ex_known_package_labels].present? ? JSON.parse(params[:ex_known_package_labels]) : []
  params[:package_labels] = pkg_lbls + ex_knwn_pkg_lbls
  
  @manifest = Manifest.find_by_number_and_service_provider_id(params[:trip_number], current_user.company.id)
  if @manifest.build_manifest_deps_packages_from_unload_manifest(JSON.parse(params[:un_known_package_labels]), params[:package_labels], JSON.parse(params[:damaged_package_labels]),  params[:deps_images], current_user, params[:trip_scan_complete])
    render json: { success: "Trip is Complete and DEPS yet to be Verified." }.as_json
  else
    render json: { error: "Error in completing the Trip and confirming DEPS!" }.as_json
  end 
end
 
def confirm_deps
  deps_incident_attrs = deps_incident_attrs_from_unload(params, @manifest.presence)
  
  pkgs = []
  pkgs << params[:package_labels].split(',') if params[:package_labels].presence
  pkgs << params[:ex_known_package_labels].split(',') if params[:ex_known_package_labels].present?
  
  params[:un_known_package_labels] = params[:un_known_package_labels].split(',') if params[:un_known_package_labels].present?
  params[:damaged_package_labels] = params[:damaged_package_labels].split(',') if params[:damaged_package_labels].present?

  deps_images = {}
  if params[:images].present?
    params[:images].each_with_index do |v, i|
      deps_images["no_bc_document" + "_" + i.to_s ] = v
    end
  end

  unloading_facility =  @manifest.visible_planned_stops.first.facility.presence || @manifest.final_destination_facility.presence || current_user.facility

  if unloading_facility.build_deps_incidents_from_unload_manifest(deps_incident_attrs, params[:units], params[:un_known_package_labels], pkgs.flatten.map(&:strip), params[:damaged_package_labels], deps_images, params[:trip_scan_complete], current_user)
    flash[:success] = "DEPS Incident created."
    redirect_to unload_trailer_by_package_scan_mobile2_lrs_path(manifest_id: @manifest.id)
  else
    flash[:warning] = "Error in creating DEPS."
    redirect_to confirm_deps_mobile2_lrs_path(manifest_id: @manifest.id)
  end 

end

def get_lr_numbers_for_excess
  un_known_package_labels = JSON.parse(params[:un_known_package_labels]) if params[:un_known_package_labels].present?
  @pkgs, @manifest_packages = [], []

  un_known_package_labels.each do |pkg|
    lr = Lr.fetch_by_package_label(pkg, current_user.company_id, false) 
    if lr.present?
      lr_content_count = lr.outsourced_from_lr.present? ? lr.outsourced_from_lr.lr_contents.sum(&:units) : lr.try(&:lr_contents).sum(&:units)
      @pkgs << {:_id => pkg, :lr_number => lr.try(:number), :acn => 'unload_trailer_by_package_scan', :total_packages => lr_content_count} 
    end
  end
  
  if @manifest.present?
    @manifest.manifest_packages.each do |pkg|
      @manifest_packages << {:_id => pkg.label, :lr_number => pkg.manifest_lr.lr.try(:number)} if pkg.unloaded?
    end
  end

  render json: {pkgs: @pkgs, unloaded_pkgs: @manifest_packages}
end 

private

  def deps_incident_attrs(param_attrs)
    param_attrs = {} if param_attrs.blank?
    Hash.new.tap do |hash|
      hash["status"] = DepsIncident::STATUS_OPEN
      hash["incident_type"] = DepsIncident::TYPE_EXCESS
      hash["facility_id"] = current_user.facility_id
      hash["manifest_id"] = param_attrs[:manifest_id].presence
      hash["lr_id"] = param_attrs[:mlr_id].presence
      hash["additional_notes"] = param_attrs[:additional_notes].presence
     end
  end

  def deps_incident_attrs_from_unload(param_attrs, manifest)
    param_attrs = {} if param_attrs.blank?
    Hash.new.tap do |hash|
      hash["status"] = DepsIncident::STATUS_OPEN
      hash["facility_id"] = current_user.facility_id
      hash["manifest_id"] = manifest.id if manifest.present?
     end
  end


  def get_manifest
    return if params[:trip_number].nil?
    @manifest = Manifest.where(number: params[:trip_number], service_provider_id: current_user.company.id).compact.first
    @manifest = @manifest.closed_or_dispatched? ? @manifest : nil if @manifest.present?
  end

  def get_lr
    return if params[:number].nil?
    @lr = Lr.where(number: params[:number], service_provider_id: current_user.company.id).compact.first
    @lr = @lr.closed_or_dispatched? ? @lr : nil if @lr.present?
  end

  def get_packages
    if @manifest.present?
      @package_labels = @manifest.lrs.map(&:package_labels).flatten.compact.uniq.reject(&:blank?)
    elsif @lr.present?
      @package_labels = @lr.package_labels.flatten.compact.uniq.reject(&:blank?)
    end
  end


end                                                                                                                               