class PodsController < ApplicationController
 before_action :login_required
 before_action :get_pod_dates

 def commercial_dashboard
   @total_to_be_received, @less_than_min_days, @less_than_max_days, @greater_than_max_days, @received, @reached, @dispatched = {},{},{},{},{},{},{}
   selected_cust_ids = Set[]

   customer_ids = current_user.has_privilege?(:search_consignment_across_facilities) ?
                     current_company.primary_customer_ids :
                     current_user.subscribed_customer_ids

   pods = Pod.where(status: [Pod::INITIAL , Pod::IN_TRANSIT, Pod::RECEIVED, Pod::RECEIVED_BY_COMMERCIAL])
   pods = pods.joins(:lr).where("transport_orders.service_provider_id = ?", current_company.id)
   pods = pods.where(customer_id: customer_ids).group(['customer_id', 'status']).count

   pods.each do |cust_id_and_status, count|
     cust_id, status = cust_id_and_status
     selected_cust_ids.add(cust_id)
     case status
     when Pod::INITIAL then @total_to_be_received[cust_id] = count
     when Pod::IN_TRANSIT then @dispatched[cust_id] = count
     when Pod::RECEIVED then @received[cust_id] = count
     when Pod::RECEIVED_BY_COMMERCIAL then @reached[cust_id] = count
     end
   end

   min_days_pods = Pod.where(status: Pod::INITIAL).where(customer_id: @total_to_be_received.keys).less_than_min_days.group(:customer_id).count
   max_days_pods = Pod.where(status: Pod::INITIAL).where(customer_id: @total_to_be_received.keys).less_than_max_days.group(:customer_id).count

   min_days_pods.each { |cust_id, count| @less_than_min_days[cust_id] = count }
   max_days_pods.each { |cust_id, count| @less_than_max_days[cust_id] = count }

   @total_to_be_received.each do |cust_id, count|
     @greater_than_max_days[cust_id] = [count - (@less_than_min_days[cust_id].to_i + @less_than_max_days[cust_id].to_i), 0].max
   end

   @customers = current_company.primary_customers.where(id: selected_cust_ids.to_a).order(:name).select('companies.name, companies.id').all
 end

  def branch_dashboard
    @total_to_be_received, @less_than_min_days, @less_than_max_days, @greater_than_max_days, @received ={},{},{},{},{}
    selected_facilities_ids = Set[]

    facilities_ids = current_user.has_privilege?(:search_consignment_across_facilities) ?
                     current_company.facilities.pluck(:id):
                     current_user.facilities.pluck(:id)

    pods = Pod.where(status: Pod::INITIAL).where(pod_branch_id: facilities_ids)
    pods = pods.joins(:lr).where("transport_orders.service_provider_id = ?", current_company.id)
    pods = pods.group(:pod_branch_id).count

    pods.each do |branch_id, count|
      selected_facilities_ids.add(branch_id)
      @total_to_be_received[branch_id] = count
    end

    current_branch_pods = Pod.where(status: Pod::RECEIVED).where(current_branch_id: facilities_ids).group(:current_branch_id).count

    current_branch_pods.each do |branch_id, count|
      selected_facilities_ids.add(branch_id)
      @received[branch_id] = count
    end

    min_days_pods = Pod.where(status: Pod::INITIAL).where(pod_branch_id: @total_to_be_received.keys).less_than_min_days.group(:pod_branch_id).count
    max_days_pods = Pod.where(status: Pod::INITIAL).where(pod_branch_id: @total_to_be_received.keys).less_than_max_days.group(:pod_branch_id).count

    min_days_pods.each { |branch_id, count| @less_than_min_days[branch_id] = count }
    max_days_pods.each { |branch_id, count| @less_than_max_days[branch_id] = count }

    @total_to_be_received.each do |branch_id, count|
      @greater_than_max_days[branch_id] = [count - (@less_than_min_days[branch_id].to_i + @less_than_max_days[branch_id].to_i), 0].max
    end
   
    @facilities = Facility.where(id: selected_facilities_ids.to_a).order(:name).select('facilities.name, facilities.id').all
  end

 def pod_lists
  @facility = Facility.find(params[:facility]) if params[:facility].present?
  @customer = Company.find(params[:customer]) if params[:customer].present?
 
  @name = @facility.present? ? @facility.name : @customer.name
  query = @facility.pods.status_query(Pod::INITIAL) if @facility.present?
  query = @customer.pods.status_query(Pod::INITIAL) if @customer.present?
  query = query.joins(:lr).where("transport_orders.service_provider_id = ?", current_company.id)

  @data  = params[:data_criteria] 
    if @data == "Total to be received"
       @lrs = query
    elsif @data == "Delivered < #{@min} days"
       @lrs = query.less_than_min_days
    elsif @data == "Delivered < #{@max} days"
       @lrs = query.less_than_max_days
    elsif @data == "Delivered > #{@max} days"
       @lrs = query.greater_than_max_days
    elsif @data == "Received at branch"
       @lrs = @facility.current_branch_pods.status_query(Pod::RECEIVED)  if @facility.present? 
       @lrs = @customer.pods.status_query(Pod::RECEIVED)  if @customer.present?
    elsif @data == "Dispatched"
       @lrs = @customer.pods.status_query(Pod::IN_TRANSIT)
    elsif @data == "Received by commercials"
       @lrs = @customer.pods.status_query(Pod::RECEIVED_BY_COMMERCIAL)
    end     
 end

 def get_pod_dates
   @min = Rails.application.config.default_minimum_pod_date
   @max = Rails.application.config.default_maximum_pod_date
 end

 def close_pod
  if params[:pod_check].present?
    params[:pod_check].each do |p|
      pod = Pod.find_by_id(p)
      pod.update_attributes!(status: Pod::CLOSED, closed_date: Time.now)
      pod.lr.create_pod_events(pod,current_user.id,current_user.facility,Pod::CLOSED)
    end
      flash[:notice] = "Successfully updated POD status."
      redirect_to invoice_path(params[:invoice], :type => params[:invoice_type])
  end
 end

 def show_pod_summary
  @consignment = Lr.find(params[:consignment_id])
  @pod = @consignment.try(:pod)
  @events = @pod.events
  render_facebox_block 
 end

 def edit_pod
  @consignment = Lr.find(params[:consignment_id])
  @pod = @consignment.try(:pod)
  render_facebox_block 
 end

 def update_pod
   pod = Pod.find_by_id(params[:pod_id])
   @consignment = params[:consignment]
   clean_pod = params[:clean_pod] == "on"? true : false
   pod.update_attributes!(clean_pod: clean_pod, pod_notes: params[:pod][:notes])
   if !clean_pod
    pod.lr.create_pod_events(pod,current_user.id,current_user.facility,Event::UNCLEAN_POD)
   end
   if params[:close_pod].present?
      pod.update_attributes!(status: Pod::CLOSED, closed_date: Time.now)
      pod.lr.create_pod_events(pod,current_user.id,current_user.facility,Pod::CLOSED)
   end
   flash[:notice] = "Successfully updated POD."
   redirect_to consignment_path(@consignment)
 end

 def record_pod
    if !params[:lr_number].nil?
       number = params[:lr_number]
      consignment = current_company.find_deliverable_consignment_by_number(number) if number.present? 
      if !consignment.nil?
        consignment = consignment.outsourced_from_lr_id.present? ? consignment.outsourced_from_lr : consignment
      end

      if consignment.nil? || consignment.internal?
        error = "Enter valid Consignment/LR# Number"
      elsif consignment.delivered_at.blank?
        error = "Enter Delivered Consignment/LR# Number"
      elsif !consignment.provided_service_option.physical_pod_required?
        error = "Consignment is not configured for Physical POD"
      elsif consignment.cannot_receive_pod?
        error = "POD for this Consignment is already dispatched/received by commercial"
      elsif consignment.canceled?
        error = "Consignment is cancelled."
      end
      if error.nil?
         emr = EventMasterRecord.find_by_entity_type_and_name("Lr", Event::POD_COPY_RECEIVED)
         consignment.update_pod_record_status(current_user.id,emr.id)  

         consignment.events.create!(:creator_id => current_user.id,
                          :event_master_record_id => emr.try(:id),
                          :occurred_at => Time.now,
                          :location_type => 'event_facility',
                          :event_location_facility_id => current_user.facility.try(:id),
                          :event_location => current_user.facility.try(:name),
                          :description => "POD Copy Received")

         render json: {lr_id: consignment.id, lr_number: consignment.number, customer: consignment.shipper.name, clean_pod: true}
      else
        render json: {error: error}
      end
    else
      render :nothing => true, :status => 200
    end
 end

 def record_physical_pod_by_scanning
 end

 def record_clean_pod
   pod = Lr.find(params[:pod_id]).try(:pod)
   clean_pod = params[:clean_pod_value]
   pod.update_attributes!(clean_pod: clean_pod, pod_notes: params[:pod][:notes])
   if !pod.clean_pod
    pod.lr.create_pod_events(pod,current_user.id,current_user.facility,Event::UNCLEAN_POD)
   end
     respond_to do |format|
      format.js {}
    end
 end

 def add_pods_to_internal_consignment
  if !params[:internal_consignment_id].nil? && !params[:lr_number].nil?
      internal_consignment = current_company.lrs.where(id: params[:internal_consignment_id]).last
      number = params[:lr_number]
      
      consignment = current_company.find_deliverable_consignment_by_number(number) if number.present? 
      if !consignment.nil?
        consignment = consignment.outsourced_from_lr_id.present? ? consignment.outsourced_from_lr : consignment
      end

      emr = EventMasterRecord.find_by_entity_type_and_name("Pod", Pod::RECEIVED)
      active_consignment_pod = InternalConsignmentPod.where(pod_id: consignment.pod.id).select{|pod| pod.lr.state == Lr::CREATED} if !consignment.nil? && consignment.pod.present?

      if consignment.nil? 
        error = "Enter valid Consignment/LR# Number"
      elsif !consignment.provided_service_option.physical_pod_required?
        error = "Consignment is not configured for Physical POD"
      elsif !consignment.pod.present? || consignment.pod.not_received?
        error = "Consignment is not yet received."
      elsif consignment.cannot_receive_pod?
        error = "POD for this Consignment is already dispatched/received by commercial/closed"
      elsif  active_consignment_pod.present?
        error = "POD is already added to Consignment"
      end
      if error.nil? 
         internal_consignment.internal_consignment_pods.create(pod_id: consignment.pod.id)
         total_count = internal_consignment.internal_consignment_pods.count if internal_consignment.internal_consignment_pods.present?
         received_at_branch_date = consignment.pod.received_at_branch_date.to_date
         pod_branch = consignment.pod.branch_facility_name(consignment.pod.pod_branch_id)
         current_branch = consignment.pod.branch_facility_name(consignment.pod.current_branch_id)
         customer = consignment.shipper.name
         render json: {lr_id: consignment.id, lr_number: consignment.number, pod_branch: pod_branch , received_at_branch_date: received_at_branch_date, customer: customer, total_count: total_count,current_branch: current_branch}
      else
        render json: {error: error}
      end
    else
      render :nothing => true, :status => 200
    end
 end

 def remove_pod_from_internal_consignment
   internal_consignment = current_company.lrs.where(id: params[:internal_consignment]).last
   pod = InternalConsignmentPod.where(lr_id: internal_consignment.id, pod_id: params[:pod]).first&.destroy
   redirect_to get_internal_consignment_pods_consignment_path(internal_consignment)
 end

end


