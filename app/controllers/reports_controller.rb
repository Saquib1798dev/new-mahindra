require 'gchart'
class ReportsController < DesktopController
before_action :login_required, :except => [:download_report_zip]
before_action :set_menu_to_reports
# Please add any new report to list below
around_action :restrict_concurrent_reports_request,
               only: [:service_provider_delivery_performance_report, :customer_delivery_performance_report, :delivery_summary_report, :delivery_report,
                      :shipment_summary_report, :secondary_lr_or_challan_report, :consignment_status_report, :consignment_events_report, :request_status_report,
                      :proc_efficiency_report, :pl_report, :pl_report_list, :vehicle_pl_report, :vehicle_pl_report_trip_list, :cost_contributers_list,
                      :monthly_target_report, :inventory_report, :inventory_audit_report, :empty_locations_report, :eway_bill_report,
                      :trip_schedule_performance_report_enhanced, :trip_schedule_performance_report, :secondary_customer_report, :service_lane_report,
                      :city_report, :indent_status_report, :indent_status_report_list, :freight_contract_report, :delivery_performance_report_consignment_list,
                      :consignment_monitoring_report, :consignment_monitoring_report_lr_list, :trip_monitoring_report, :trip_monitoring_report_trip_list,
                      :zero_freight_charge_report, :rfp_report, :delivery_delay_analysis_report, :delivery_delay_analysis_consignment_list,
                      :freight_invoice_monitoring_report, :freight_invoice_monitoring_report_lr_list, :vehicle_utilization_report,
                      :vehicle_or_driver_performance_report, :vehicle_or_driver_performance_report_trip_list, :temperature_compliance_report,
                      :freight_invoice_report, :revenue_report, :vehicle_time_utilization_report, :vehicle_time_utilization_report_list, :consignment_content_report,
                      :vehicle_distance_utilization_report, :facility_pair_distance_report, :operator_logout_report, :service_order_report,
                      :populate_supplementary_services_list, :vehicle_distance_utilization_report_challan_list]

filter_access_to :delivery_report_form, require: :shipment_and_delivery_detail_report
filter_access_to :delivery_summary_report_form, require: :delivery_summary_report
filter_access_to :shipment_summary_report_form, require: :shipment_summary_report
filter_access_to :secondary_lr_or_challan_report_form, require: :secondary_lr_or_challan_report
filter_access_to :proc_efficiency_report_form, require: :procurement_efficiency_report
filter_access_to :request_status_report_form, require: :request_status_report
filter_access_to :monthly_target_report_form, require: :monthly_target_report
filter_access_to :inventory_report_form, require: :inventory_report
filter_access_to :inventory_audit_report_form, require: :inventory_audit_report
filter_access_to :empty_locations_report_form, require: :empty_locations_report
filter_access_to :service_provider_delivery_performance_report_form, require: :service_provider_delivery_performance_report
filter_access_to :customer_delivery_performance_report_form, require: :customer_delivery_performance_report
filter_access_to :consignment_status_report_form, require: :consignment_status_report
filter_access_to :consignment_events_report_form, require: :consignment_events_report
filter_access_to :trip_schedule_performance_report_form, require: :trip_schedule_performance_report
filter_access_to :trip_schedule_performance_report_enhanced_form, require: :trip_schedule_performance_report
filter_access_to :secondary_customer_report_form, require: :secondary_customer_report
filter_access_to :service_lane_report_form, require: :service_lane_report
filter_access_to :city_report_form, require: :city_report
filter_access_to :vehicle_pl_report_form, require: :vehicle_pl_report
filter_access_to :pl_report_form, require: :pl_report
filter_access_to :freight_contract_report_form, require: :freight_contract_report
filter_access_to :consignment_monitoring_report_form, require: :consignment_monitoring_report
filter_access_to :trip_monitoring_report_form, require: :trip_monitoring_report
filter_access_to :zero_freight_charge_report_form, require: :zero_freight_charge_report
filter_access_to :rfp_report_form, require: :rfp_report
filter_access_to :delivery_delay_analysis_report_form, require: :delivery_delay_analysis_report
filter_access_to :freight_invoice_monitoring_report_form, require: :freight_invoice_monitoring_report
filter_access_to :vehicle_utilization_report_form, require: :vehicle_utilization_report
filter_access_to :vehicle_or_driver_performance_report_form, require: :vehicle_or_driver_performance_report
filter_access_to :temperature_compliance_report_form, require: :temperature_compliance_report
filter_access_to :freight_invoice_report_form, require: :freight_invoice_report
filter_access_to :revenue_report_form, require: :revenue_report
filter_access_to :vehicle_time_utilization_report_form, require: :vehicle_time_utilization_report
filter_access_to :consignment_content_report_form, require: :consignment_content_report
filter_access_to :vehicle_distance_utilization_report_form, require: :vehicle_distance_utilization_report
filter_access_to :facility_pair_distance_report_form, require: :facility_pair_distance_report
filter_access_to :indent_status_report_form, require: :indent_status_report
filter_access_to :operator_logout_report_form, require: :ct_operator_logout_report
filter_access_to :service_order_report_form, require: :service_order_report

def service_provider_delivery_performance_report_form
  get_form_for_report(params[:saved_report], ServiceProviderDeliveryPerformanceReportForm, nil)
  render_facebox_block
end

def download_report_zip
  file_path, file_name = NotificationMailer.get_report_file(params[:file_name])
  if File.exist?(file_path.to_s)
    send_file(file_path, filename: file_name, type: "application/zip")
  else
    flash[:error] = "File not found or expired"
  end
end

def service_provider_delivery_performance_report
  get_form_for_report(params[:saved_report], ServiceProviderDeliveryPerformanceReportForm, params[:service_provider_delivery_performance_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:service_provider_delivery_performance_report_form] = @form.attributes if params[:service_provider_delivery_performance_report_form].blank?
    @report_title ||= 'Service Provider Delivery Performance Report'
    @report = ServiceProviderDeliveryPerformanceReport.new(@form.attributes, current_user)
  else
    flash.now[:error] = get_error_message
    render :action => 'service_provider_delivery_performance_report_form'
  end
end

def customer_delivery_performance_report_form
  get_form_for_report(params[:saved_report], CustomerDeliveryPerformanceReportForm, nil)
  render_facebox_block
end

def customer_delivery_performance_report
  get_form_for_report(params[:saved_report], CustomerDeliveryPerformanceReportForm, params[:customer_delivery_performance_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:customer_delivery_performance_report_form] = @form.attributes if params[:customer_delivery_performance_report_form].blank?
    @report_title ||= 'Customer Delivery Performance Report'
    @report = CustomerDeliveryPerformanceReport.new(@form.attributes, current_user)
  else
    flash.now[:error] = get_error_message
    render :action => 'customer_delivery_performance_report_form'
  end
end

def home
  @base_reports = shipper? ? SavedReport.shipper_base_reports : SavedReport.base_reports
  @my_reports = current_user.saved_reports
  @shared_reports = current_user.accessible_shared_reports
  @custom_reports = current_user.custom_reports
end

def delivery_summary_report_form
  render_facebox_block
end

def delivery_summary_report
  if params[:criteria].present?
    check_date_range('delivery_summary_report_form', params)
    @report   = Lr.prepare_shipments_by_customers_report(current_user, params[:criteria])
    @criteria = params[:criteria]
    if params[:criteria][:format] == CSV_FORMAT
      send_data ReportRecord.to_csv(@report.csv_stats), :filename => attachment_file_name('Shipments_By_Customers', '', params[:criteria][:start_date], params[:criteria][:end_date], 'csv'),
                                          :type => 'text/csv', :disposition => 'inline'
    else
      #render :layout => 'report'
    end
  else
    redirect_to reports_path
  end
end

def delivery_report_form
  get_form_for_report(params[:saved_report], DeliveryReportForm, nil)
  render_facebox_block
end

def delivery_report
  get_form_for_report(params[:saved_report], DeliveryReportForm, params[:delivery_report_form], return_empty_form=false)
t0 = Time.now
Rails.logger.info "########## delivery report start #{current_user.email} #{Time.now}"
Rails.logger.info "########## delivery report params #{current_user.email} #{Time.now} #{@form.try(:attributes).inspect}"

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= "Shipment and Delivery Detail Report"
    if valid_action_for?(params[:delivery_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'delivery_report_form', params[:emails])
    else
    params[:delivery_report_form] = @form.attributes if params[:delivery_report_form].blank? ## for saving new report while running a saved report
    @report = DeliveryReport.new(@form.attributes, current_user)
Rails.logger.info "########## delivery report end #{current_user.email} #{Time.now} [#{Time.now - t0}]"
    render_report(attachment_file_name(@report_title, @report.consignor_facility_name, @report.start_date, @report.end_date),params[:emails])
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'delivery_report_form'
  end
end

def shipment_summary_report_form
  get_form_for_report(params[:saved_report], ShipmentSummaryReportForm, nil)
  render_facebox_block
end

def shipment_summary_report
  get_form_for_report(params[:saved_report], ShipmentSummaryReportForm, params[:shipment_summary_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:shipment_summary_report_form] = @form.attributes if params[:shipment_summary_report_form].blank? ## for saving new report while running a saved report
    @report_title ||= "Shipment Summary Report"
    @report = ShipmentSummaryReport.new(@form.attributes)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'shipment_summary_report_form'
  end
end

def secondary_lr_or_challan_report_form
  @current_user = current_user
  get_form_for_report(params[:saved_report], SecondaryLrOrChallanReportForm, nil)
  render_facebox_block
end

def secondary_lr_or_challan_report
  get_form_for_report(params[:saved_report], SecondaryLrOrChallanReportForm, params[:secondary_lr_or_challan_report_form], return_empty_form=false)
t0 = Time.now
Rails.logger.info "########## secondary_lr report start #{current_user.email} #{Time.now}"
Rails.logger.info "########## secondary_lr report params #{current_user.email} #{@form.try(:attributes).inspect}"

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Secondary Lr/Challan Report'
    if valid_action_for?(params[:secondary_lr_or_challan_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'secondary_lr_or_challan_report_form', params[:emails])
    else
      params[:secondary_lr_or_challan_report_form] = @form.attributes if params[:secondary_lr_or_challan_report_form].blank? ## for saving new report while running a saved report
      @report = SecondaryLrOrChallanReport.new(@form.attributes, current_user)
Rails.logger.info "########## secondary_lr report end #{current_user.email} #{Time.now} [#{Time.now - t0}]"
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'secondary_lr_or_challan_report_form'
  end
end

def consignment_status_report_form
  get_form_for_report(params[:saved_report], ConsignmentStatusReportForm, nil)
  render_facebox_block
end

def consignment_status_report
  get_form_for_report(params[:saved_report], ConsignmentStatusReportForm, params[:consignment_status_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Consignment Status Report'
    if valid_action_for?(params[:consignment_status_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'consignment_status_report_form', params[:emails])
    else
      params[:consignment_status_report_form] = @form.attributes if params[:consignment_status_report_form].blank? ## for saving new report while running a saved report
      @report = ConsignmentStatusReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'consignment_status_report_form'
  end
end

def consignment_events_report_form
  get_form_for_report(params[:saved_report], ConsignmentEventsReportForm, nil)
  render_facebox_block
end

def consignment_events_report
  get_form_for_report(params[:saved_report], ConsignmentEventsReportForm, params[:consignment_events_report_form], return_empty_form=false)
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Consignment Events Report'
    if valid_action_for?(params[:consignment_events_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'consignment_events_report_form', params[:emails])
    else
      params[:consignment_events_report_form] = @form.attributes if params[:consignment_events_report_form].blank? ## for saving new report while running a saved report
      @report = ConsignmentEventsReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'consignment_events_report_form'
  end
end

def request_status_report_form
  get_form_for_report(params[:saved_report], RequestStatusReportForm, nil)
  render :action => 'request_status_report_form'
end

def request_status_report
  get_form_for_report(params[:saved_report], RequestStatusReportForm, params[:request_status_report_form], return_empty_form=false)

  @base_report_title = "Request Status Report"

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= @base_report_title
    if valid_action_for?(params[:request_status_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'request_status_report_form', params[:emails])
    else
      params[:request_status_report_form] = @form.attributes if params[:request_status_report_form].blank? ## for saving new report while running a saved report
      @report = RequestStatusReport.new(@form.attributes)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'request_status_report_form'
  end
end

def proc_efficiency_report_form
  get_form_for_report(params[:saved_report], ProcEfficiencyReportForm, nil)
  render_facebox_block
end

def proc_efficiency_report
  get_form_for_report(params[:saved_report], ProcEfficiencyReportForm, params[:proc_efficiency_report_form], return_empty_form=false)
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Procurement Efficiency Report'
    if valid_action_for?(params[:proc_efficiency_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'proc_efficiency_report_form', params[:emails])
    else
      params[:proc_efficiency_report_form] = @form.attributes if params[:proc_efficiency_report_form].blank? ## for saving new report while running a saved report
      @report = ProcEfficiencyReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'proc_efficiency_report_form'
  end
end

def pl_report_form
  get_form_for_report(params[:saved_report],PlReportForm, nil)
  render_facebox_block
end

def pl_report
  get_form_for_report(params[:saved_report], PlReportForm, params[:pl_report_form], return_empty_form=false)
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'P&L Report'
    if valid_action_for?(params[:pl_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'pl_report_form', params[:emails])
    else
    params[:pl_report_form] = @form.attributes if params[:pl_report_form].blank? ## for saving new report while running a saved  
    @report = PlReport.new(@form.attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  end
  else
    flash.now[:error] = get_error_message
    render :action => 'pl_report_form'
  end
end

def pl_report_list
  get_form_for_report(params[:saved_report], PlReportForm, params[:pl_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:list].present? ? @form.attributes.merge(params[:list]) : @form.attributes
    @report_title ||= 'Profit & Loss Report'
    @report = PlReportList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_pl_report_form'
  end
end

def vehicle_pl_report_form
  get_form_for_report(params[:saved_report], VehiclePlReportForm, nil)
  render_facebox_block
end

def vehicle_pl_report
  get_form_for_report(params[:saved_report], VehiclePlReportForm, params[:vehicle_pl_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    if @form.display_type ==  VehiclePlReportForm::DETAIL
      redirect_to vehicle_pl_report_trip_list_path(:list =>Hash[[].push ["report_format",@form.report_format],["display_type",@form.display_type],["date_range_type",@form.date_range_type],["start_date", @form.start_date],["end_date", @form.end_date],["type",@form.type]])
    else
      @report_title ||= 'Vehicle P&L Report'
      if valid_action_for?(params[:vehicle_pl_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'vehicle_pl_report_form', params[:emails])
     else
      params[:vehicle_pl_report_form] = @form.attributes if params[:vehicle_pl_report_form].blank? ## for saving new report while running a saved
      @report = VehiclePlReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_pl_report_form'
  end
end

def vehicle_pl_report_trip_list
  get_form_for_report(params[:saved_report], VehiclePlReportForm, params[:vehicle_pl_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:list].present? ? @form.attributes.merge(params[:list]) : @form.attributes
    @form.report_format = attributes["report_format"] if attributes["display_type"].present?
    @report_title ||= 'Vehicle P&L Report'
    @report = VehiclePlReportTripList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_pl_report_form'
  end
end

def cost_contributers_list
  @transport_order    = TransportOrder.find_by_id(params[:id])
  cost_contributers   = @transport_order.cost_contributers
  shipx_customer      = ServiceProvider.where(id: cost_contributers.map(&:cost_service_provider_id)).all.select(&:shipx_customer?)
  if shipx_customer.present?
    query = TransportOrderCostRevenue.where(revenue_service_provider_id: cost_contributers.map(&:cost_service_provider_id))
    query = query.where(revenue_contributer_id: cost_contributers.map(&:cost_contributer_id))
    revenue_contributers = query.all.uniq.compact
    @shipx_customer = shipx_customer if revenue_contributers.present?
  end
  @cost_revenue = @shipx_customer.present? ? revenue_contributers : cost_contributers
end

def monthly_target_report_form
  get_form_for_report(params[:saved_report], MonthlyTargetReportForm, nil)
  render_facebox_block
end

def monthly_target_report
  get_form_for_report(params[:saved_report], MonthlyTargetReportForm, params[:monthly_target_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:monthly_target_report_form] = @form.attributes if params[:monthly_target_report_form].blank? ## for saving new report while running a saved report
    @report_title ||= 'Monthly Target Report'
    @report = MonthlyTargetReport.new(@form.attributes)
    render_report(simple_file_name(@report_title, @report.facility_name, @report.start_date.year, @report.start_date.month))
  else
    flash.now[:error] = get_error_message
    render :action => 'monthly_target_report_form'
  end
end

def inventory_report_form
  get_form_for_report(params[:saved_report], InventoryReportForm, nil)
  render_facebox_block
end

def inventory_report
  get_form_for_report(params[:saved_report], InventoryReportForm, params[:inventory_report_form], return_empty_form=false)
  @form.current_user_id = current_user.id

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:inventory_report_form] = @form.attributes if params[:inventory_report_form].blank? ## for saving new report while running a saved report
    @report_title ||= 'Inventory Report'
    @report = InventoryReport.new(@form.attributes)
    render_report(attachment_file_name(@report_title, @report.facility_id, @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'inventory_report_form'
  end
end

def inventory_audit_report_form
  get_form_for_report(params[:saved_report], InventoryAuditReportForm, nil)
  render_facebox_block
end

def inventory_audit_report
  get_form_for_report(params[:saved_report], InventoryAuditReportForm, params[:inventory_audit_report_form], return_empty_form=false)
  @form.current_user_id = current_user.id

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:inventory_audit_report_form] = @form.attributes if params[:inventory_audit_report_form].blank? ## for saving new report while running a saved report
    @report_title ||= "Inventory Audit Report"
    @report = InventoryAuditReport.new(@form.attributes)
    render_report(attachment_file_name(@report_title, @report.facility_id, @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'inventory_audit_report_form'
  end
end

def empty_locations_report_form
  get_form_for_report(params[:saved_report], EmptyLocationsReportForm, nil)
  render_facebox_block
end

def empty_locations_report
  get_form_for_report(params[:saved_report], EmptyLocationsReportForm, params[:empty_locations_report_form], return_empty_form=false)
  @form.current_user_id = current_user.id

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:empty_locations_report_form] = @form.attributes if params[:empty_locations_report_form].blank? ## for saving new report while running a saved report
    @report_title ||= 'Space Utilization Report'
    @report = EmptyLocationsReport.new(@form.attributes)
    render_report(attachment_file_name(@report_title, @report.facility_id, @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'empty_locations_report_form'
  end
end

def eway_bill_report_form
  get_form_for_report(params[:saved_report], EwayBillReportForm, nil)
  render_facebox_block
end

def eway_bill_report
  get_form_for_report(params[:saved_report],EwayBillReportForm, params[:eway_bill_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Eway Bill Report'
    if valid_action_for?(params[:eway_bill_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'eway_bill_report_form', params[:emails])
    else
      params[:eway_bill_report_form] = @form.attributes if params[:eway_bill_report_form].blank?
      @report = EwayBillReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'eway_bill_report_form'
  end
end

def trip_schedule_performance_report_enhanced_form
  get_form_for_report(params[:saved_report], TripSchedulePerformanceReportEnhancedForm, nil)
  render_facebox_block
end

def trip_schedule_performance_report_enhanced
  get_form_for_report(params[:saved_report],TripSchedulePerformanceReportEnhancedForm, params[:trip_schedule_performance_report_enhanced_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Trip Schedule Performance Report'
    if valid_action_for?(params[:trip_schedule_performance_report_enhanced_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'trip_schedule_performance_report_enhanced_form', params[:emails])
    else
      params[:trip_schedule_performance_report_enhanced_form] = @form.attributes if params[:trip_schedule_performance_report_enhanced_form].blank?
      @report = TripSchedulePerformanceReportEnhanced.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'trip_schedule_performance_report_enhanced_form'
  end
end

 def trip_schedule_performance_report_form
  get_form_for_report(params[:saved_report], TripSchedulePerformanceReportForm, nil)
  render_facebox_block
end

def trip_schedule_performance_report
  get_form_for_report(params[:saved_report],TripSchedulePerformanceReportForm, params[:trip_schedule_performance_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Trip Schedule Performance Report'
    if valid_action_for?(params[:trip_schedule_performance_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'trip_schedule_performance_report_form', params[:emails])
    else
      params[:trip_schedule_performance_report_form] = @form.attributes if params[:trip_schedule_performance_report_form].blank?
      @report = TripSchedulePerformanceReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'trip_schedule_performance_report_form'
  end
end

def secondary_customer_report_form
  get_form_for_report(params[:saved_report], SecondaryCustomerReportForm, nil)
  render_facebox_block
end

def secondary_customer_report
  get_form_for_report(params[:saved_report], SecondaryCustomerReportForm, params[:secondary_customer_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Customer Report'
    if valid_action_for?(params[:secondary_customer_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'secondary_customer_report_form', params[:emails])
    else
      params[:secondary_customer_report_form] = @form.attributes if params[:secondary_customer_report_form].blank? ## for saving new report while running a saved report
      @report = SecondaryCustomerReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'secondary_customer_report_form'
  end
end

def service_lane_report_form
  get_form_for_report(params[:saved_report], ServiceLaneReportForm, nil)
  render_facebox_block
end

def service_lane_report
  get_form_for_report(params[:saved_report], ServiceLaneReportForm, params[:service_lane_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Service Lane Report'
    if valid_action_for?(params[:service_lane_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'service_lane_report_form', params[:emails])
    else
      params[:service_lane_report_form] = @form.attributes if params[:service_lane_report_form].blank? ## for saving new report while running a saved
      @report = ServiceLaneReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'service_lane_report_form'
  end
end

def city_report_form
  get_form_for_report(params[:saved_report], CityReportForm, nil)
  render_facebox_block
end

def city_report
  get_form_for_report(params[:saved_report], CityReportForm, params[:city_report_form], return_empty_form=false)
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'City Report'
    if valid_action_for?(params[:city_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'city_report_form', params[:emails])
    else
      params[:city_report_form] = @form.attributes if params[:city_report_form].blank? ## for saving new report while running a saved
      @report = CityReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'city_report_form'
  end
end

def indent_status_report_form
  get_form_for_report(params[:saved_report], IndentStatusReportForm, nil)
  render_facebox_block
end

def indent_status_report
  get_form_for_report(params[:saved_report], IndentStatusReportForm, params[:indent_status_report_form], return_empty_form=false)
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
      @report_title ||= 'Vehicle Placement Report'
    if valid_action_for?(params[:indent_status_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'indent_status_report_form', params[:emails])
    else
      params[:indent_status_report_form] = @form.attributes if params[:indent_status_report_form].blank? ## for saving new report while running a saved
      @report = IndentStatusReport.new(@form.attributes, current_user)      
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'indent_status_report_form'
  end  
end

def indent_status_report_list
  get_form_for_report(params[:saved_report], IndentStatusReportForm, params[:indent_status_report_form], return_empty_form=false)
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:list].present? ? @form.attributes.merge(params[:list]) : @form.attributes  
    if params[:report_format].present? && params[:report_format] == XLS_FORMAT
      attributes = attributes.merge({'report_format'=> params['report_format']})
      @form.report_format = XLS_FORMAT 
    end
    @report_title ||= 'Vehicle Placement Report'
    @report = IndentStatusReportList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'indent_status_report_list_path'
  end
end

def freight_contract_report_form
  get_form_for_report(params[:saved_report], FreightContractReportForm, nil)
  render_facebox_block
end

def freight_contract_report
  get_form_for_report(params[:saved_report], FreightContractReportForm, params[:freight_contract_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Freight Contract Report'
    if valid_action_for?(params[:freight_contract_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'freight_contract_report_form', params[:emails])
    else
      params[:freight_contract_report_form] = @form.attributes if params[:freight_contract_report_form].blank? ## for saving new report while running a saved report
      @report = FreightContractReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'freight_contract_report_form'
  end
end

def delivery_performance_report_consignment_list
  if params[:customer_consignment_list].present?
    get_form_for_report(params[:saved_report], CustomerDeliveryPerformanceReportForm, params[:customer_delivery_performance_report_form], return_empty_form=false)
  else
    get_form_for_report(params[:saved_report], ServiceProviderDeliveryPerformanceReportForm, params[:service_provider_delivery_performance_report_form], return_empty_form=false)
  end

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:customer_consignment_list].present? ? @form.attributes.merge(params[:customer_consignment_list]) : @form.attributes.merge(params[:vendor_consignment_list])
    @report = DeliveryPerformanceConsignmentList.new(attributes, current_user)
  else
    flash.now[:error] = get_error_message
    render :action => params[:customer_consignment_list].present? ? 'customer_delivery_performance_report_form' : 'service_provider_delivery_performance_report_form'
  end
end

def consignment_monitoring_report_form
  get_form_for_report(params[:saved_report], ConsignmentMonitoringReportForm, nil)
  render_facebox_block
end

def consignment_monitoring_report
  get_form_for_report(params[:saved_report], ConsignmentMonitoringReportForm, params[:consignment_monitoring_report_form], return_empty_form=false)
t0 = Time.now
Rails.logger.info "########## consignment_monitor report start #{current_user.email} #{Time.now}"
Rails.logger.info "########## consignment_monitor report params #{current_user.email} #{@form.try(:attributes).inspect}"


  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:consignment_monitoring_report_form] = @form.attributes if params[:consignment_monitoring_report_form].blank?
    @report_title ||= 'Consignment Monitoring Report'
    @report = ConsignmentMonitoringReport.new(@form.attributes, current_user)
Rails.logger.info "########## consignment_monitor report end #{current_user.email} #{Time.now} [#{Time.now - t0}]"
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'consignment_monitoring_report_form'
  end
end

def consignment_monitoring_report_lr_list
  get_form_for_report(params[:saved_report], ConsignmentMonitoringReportForm, params[:consignment_monitoring_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:list].present? ? @form.attributes.merge(params[:list]) : @form.attributes
    if params[:report_format].present? && params[:report_format] == XLS_FORMAT
      attributes = attributes.merge({'report_format'=> params['report_format']})
      @form.report_format = XLS_FORMAT 
    end
    @report_title ||= 'Consignment Monitoring Report Lr List'
    @report = ConsignmentMonitoringReportLrList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'consignment_monitoring_report_lr_list'
  end
end

def trip_monitoring_report_form
  get_form_for_report(params[:saved_report], TripMonitoringReportForm, nil)
  render_facebox_block
end

def trip_monitoring_report
  get_form_for_report(params[:saved_report], TripMonitoringReportForm, params[:trip_monitoring_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:trip_monitoring_report_form] = @form.attributes if params[:trip_monitoring_report_form].blank?
    @report_title ||= 'Trip Monitoring Report'
    @report = TripMonitoringReport.new(@form.attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'trip_monitoring_report_form'
  end
end

def trip_monitoring_report_trip_list
  get_form_for_report(params[:saved_report], TripMonitoringReportForm, params[:trip_monitoring_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:list].present? ? @form.attributes.merge(params[:list]) : @form.attributes
    if params[:report_format].present? && params[:report_format] == XLS_FORMAT
      attributes = attributes.merge({'report_format'=> params['report_format']})
      @form.report_format = XLS_FORMAT 
    end
    @report_title ||= 'Trip Monitoring Report Trip List'
    @report = TripMonitoringReportTripList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'trip_monitoring_report_trip_list'
  end
end

def zero_freight_charge_report_form
  get_form_for_report(params[:saved_report], ZeroFreightChargeReportForm, nil)
  render_facebox_block
end

def zero_freight_charge_report
  get_form_for_report(params[:saved_report], ZeroFreightChargeReportForm, params[:zero_freight_charge_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Zero Freight Charge Report'
    if valid_action_for?(params[:zero_freight_charge_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'zero_freight_charge_report_form', params[:emails])
    else
      params[:zero_freight_charge_report_form] = @form.attributes if params[:zero_freight_charge_report_form].blank?
      @report = ZeroFreightChargeReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'zero_freight_charge_report_form'
  end
end

def rfp_report_form
  get_form_for_report(params[:saved_report], RfpReportForm, nil)
  render_facebox_block
end

def rfp_report
  get_form_for_report(params[:saved_report], RfpReportForm, params[:rfp_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'RFP Report'
    if valid_action_for?(params[:rfp_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'rfp_report_form', params[:emails])
    else
      params[:rfp_report_form] = @form.attributes if params[:rfp_report_form].blank?
      @report = RfpReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', '',''))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'rfp_report_form'
  end
end

def delivery_delay_analysis_report_form
  get_form_for_report(params[:saved_report], DeliveryDelayAnalysisReportForm, nil)
  render_facebox_block
end

def delivery_delay_analysis_report
  get_form_for_report(params[:saved_report], DeliveryDelayAnalysisReportForm, params[:delivery_delay_analysis_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:delivery_delay_analysis_report_form] = @form.attributes if params[:delivery_delay_analysis_report_form].blank?
    @report_title ||= 'Delivery Delay Analysis Report'
    @report = DeliveryDelayAnalysisReport.new(@form.attributes, current_user)
  else
    flash.now[:error] = get_error_message
    render :action => 'delivery_delay_analysis_report_form'
  end
end

def delivery_delay_analysis_consignment_list
  get_form_for_report(params[:saved_report], DeliveryDelayAnalysisReportForm, params[:delivery_delay_analysis_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes =  @form.attributes.merge(params[:delay_consignment_list])
    @report = DeliveryDelayAnalysisConsignmentList.new(attributes, current_user)
  else
    flash.now[:error] = get_error_message
    render :action => 'delivery_delay_analysis_consignment_list'
  end
end

def freight_invoice_monitoring_report_form
  get_form_for_report(params[:saved_report], FreightInvoiceMonitoringReportForm, nil)
  render_facebox_block
end

def freight_invoice_monitoring_report
  get_form_for_report(params[:saved_report], FreightInvoiceMonitoringReportForm, params[:freight_invoice_monitoring_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:freight_invoice_monitoring_report_form] = @form.attributes if params[:freight_invoice_monitoring_report_form].blank?
    @report_title ||= 'Freight Invoice Monitoring Report'
    @report = FreightInvoiceMonitoringReport.new(@form.attributes, current_user)
  else
    flash.now[:error] = get_error_message
    render :action => 'freight_invoice_monitoring_report_form'
  end
end

def freight_invoice_monitoring_report_lr_list
  get_form_for_report(params[:saved_report], FreightInvoiceMonitoringReportForm, params[:freight_invoice_monitoring_report_form], return_empty_form=false)
    
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:list].present? ? @form.attributes.merge(params[:list]) : @form.attributes
    if params[:report_format].present? && params[:report_format] == XLS_FORMAT
      attributes = attributes.merge({'report_format'=> params['report_format']})
      @form.report_format = XLS_FORMAT 
    end
    @report_title ||= 'Freight Invoice Monitoring Report Lr List'
    @report = FreightInvoiceMonitoringReportLrList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'freight_invoice_monitoring_report_lr_list'
  end
end

def vehicle_utilization_report_form
  get_form_for_report(params[:saved_report], VehicleUtilizationReportForm, nil)
  render_facebox_block
end

def vehicle_utilization_report
  get_form_for_report(params[:saved_report], VehicleUtilizationReportForm, params[:vehicle_utilization_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:vehicle_utilization_report_form] = @form.attributes if params[:vehicle_utilization_report_form].blank?
    @report_title ||= 'Vehicle Utilization Report'
    @report = VehicleUtilizationReport.new(@form.attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_utilization_report_form'
  end
end

def send_report
  attributes = ActiveSupport::JSON.decode(params[:attributes])
  #here to migrate
  Rails.logger.info("before the if statement-MailReportForUserWorker-xxxx")
  if SidekiqWorker.is_worker_active?(MailReportForUserWorker)
    Rails.logger.info("after the if statement-MailReportForUserWorker-xxxx-here the worker running MailReportForUserWorker")
    MailReportForUserWorker.set(queue: 'reports').perform_async(current_user.id, referer, attrs, emails)
  else
    Rails.logger.info("after the if statement-delayed job for mail report-xxxx-here the delayed job is running")
    NotificationMailer.send_later_with_options({queue: 'reports'}, :mail_report_for_user, current_user, referer.gsub!('_form', ''), attrs,emails)
  end
  render nothing: true
end

def vehicle_or_driver_performance_report_form
  get_form_for_report(params[:saved_report], VehicleOrDriverPerformanceReportForm, nil)
  render_facebox_block
end

def vehicle_or_driver_performance_report
  get_form_for_report(params[:saved_report], VehicleOrDriverPerformanceReportForm, params[:vehicle_or_driver_performance_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:vehicle_or_driver_performance_report_form] = @form.attributes if params[:vehicle_or_driver_performance_report_form].blank?
    @report_title ||= 'Vehicle Or Driver Performance Report'
    @report = VehicleOrDriverPerformanceReport.new(@form.attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_or_driver_performance_report_form'
  end
end

def vehicle_or_driver_performance_report_trip_list
  get_form_for_report(params[:saved_report], VehicleOrDriverPerformanceReportForm, params[:vehicle_or_driver_performance_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes =  params[:list] ? @form.attributes.merge(params[:list]) : @form.attributes
    @report_title ||= 'Vehicle Or Driver Performance Report Trip List'
    @report = VehicleOrDriverPerformanceReportTripList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_or_driver_performance_report_form'
  end
end

def temperature_compliance_report_form
  get_form_for_report(params[:saved_report], TemperatureComplianceReportForm, nil)
  render_facebox_block
end

def temperature_compliance_report
  get_form_for_report(params[:saved_report], TemperatureComplianceReportForm, params[:temperature_compliance_report_form])

  if @form.valid?
    @report_title ||= 'Temperature Compliance Report'
    if valid_action_for?(params[:temperature_compliance_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'temperature_compliance_report_form', params[:emails])
    else
      params[:temperature_compliance_report_form] = @form.attributes if params[:temperature_compliance_report_form].blank?
      @report = TemperatureComplianceReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'temperature_compliance_report_form'
  end
end

def freight_invoice_report_form
  get_form_for_report(params[:saved_report], FreightInvoiceReportForm, nil)
  render_facebox_block
end

def freight_invoice_report
  get_form_for_report(params[:saved_report], FreightInvoiceReportForm, params[:freight_invoice_report_form], return_empty_form=false)

  if @form.blank?
    flash.now[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Freight Invoice Report'
    if valid_action_for?(params[:freight_invoice_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'freight_invoice_report_form', params[:emails])
    else
      params[:freight_invoice_report_form] = @form.attributes if params[:freight_invoice_report_form].blank?
      @report = FreightInvoiceReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'freight_invoice_report_form'
  end
end

def revenue_report_form
  get_form_for_report(params[:saved_report], RevenueReportForm, nil)
  render_facebox_block
end

def revenue_report
  get_form_for_report(params[:saved_report], RevenueReportForm, params[:revenue_report_form], return_empty_form=false)

  if @form.blank?
    flash.now[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Revenue Report'
    if valid_action_for?(params[:revenue_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'revenue_report_form', params[:emails])
    else
      params[:revenue_report_form] = @form.attributes if params[:revenue_report_form].blank?
      @report = RevenueReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'revenue_report_form'
  end
end

def vehicle_time_utilization_report_form
  get_form_for_report(params[:saved_report], VehicleTimeUtilizationReportForm, nil)
  render_facebox_block
end

def vehicle_time_utilization_report
  get_form_for_report(params[:saved_report], VehicleTimeUtilizationReportForm, params[:vehicle_time_utilization_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    if params[:list].present?
      attributes = @form.attributes.merge(params[:list])
    else
      attributes = @form.attributes
    end
    if params[:report_format].present? && params[:report_format] == XLS_FORMAT
      attributes = attributes.merge({'report_format'=> params['report_format']})
      @form.report_format = XLS_FORMAT
    end
    @report_title ||= 'Vehicle Time Utilization Report'
    if valid_action_for?(params[:vehicle_time_utilization_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'vehicle_time_utilization_report_form', params[:emails])
    else
      params[:vehicle_time_utilization_report_form] = attributes
      @report = VehicleTimeUtilizationReport.new(attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_time_utilization_report_form'
  end
end

def vehicle_time_utilization_report_list
  get_form_for_report(params[:saved_report], VehicleTimeUtilizationReportForm, params[:vehicle_time_utilization_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes = params[:list].present? ? @form.attributes.merge(params[:list]) : @form.attributes
    if params[:report_format].present? && params[:report_format] == XLS_FORMAT
      attributes = attributes.merge({'report_format'=> params['report_format']})
      @form.report_format = XLS_FORMAT
    end
    @report_title ||= 'Vehicle Time Utilization Report List'
    @report = VehicleTimeUtilizationReportList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_time_utilization_report_form'
  end
end

def consignment_content_report_form
  get_form_for_report(params[:saved_report], ConsignmentContentReportForm, nil)
  render_facebox_block
end

def consignment_content_report
  get_form_for_report(params[:saved_report], ConsignmentContentReportForm, params[:consignment_content_report_form], return_empty_form=false)
  
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= "Consignment Content Report"
    if valid_action_for?(params[:consignment_content_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'consignment_content_report_form', params[:emails])
    else
      params[:consignment_content_report_form] = @form.attributes if params[:consignment_content_report_form].blank? ## for saving new report while running a saved report
      @report = ConsignmentContentReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, @report.consignor_facility_name, @report.start_date, @report.end_date))
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'consignment_content_report_form'
  end
end

def vehicle_distance_utilization_report_form
  get_form_for_report(params[:saved_report], VehicleDistanceUtilizationReportForm, nil)
  render_facebox_block
end

def vehicle_distance_utilization_report
  get_form_for_report(params[:saved_report], VehicleDistanceUtilizationReportForm, params[:vehicle_distance_utilization_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    params[:vehicle_distance_utilization_report_form] = @form.attributes if params[:vehicle_distance_utilization_report_form].blank? ## for saving new report while running a saved report
    @report_title ||= "Vehicle Distance Utilization Report"
    @report = VehicleDistanceUtilizationReport.new(@form.attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_distance_utilization_report_form'
  end
end

def facility_pair_distance_report_form
  get_form_for_report(params[:saved_report], FacilityPairDistanceReportForm, nil)
  render_facebox_block
end

def facility_pair_distance_report
  get_form_for_report(params[:saved_report], FacilityPairDistanceReportForm, params[:facility_pair_distance_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= "Facility Pair Distance Report"
    if valid_action_for?(params[:facility_pair_distance_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'facility_pair_distance_report_form', params[:emails])
    else
    params[:facility_pair_distance_report_form] = @form.attributes if params[:facility_pair_distance_report_form].blank? ## for saving new report while running a saved report
    @report = FacilityPairDistanceReport.new(@form.attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date), params[:emails])
    end      
  else
    flash.now[:error] = get_error_message
    render :action => 'facility_pair_distance_report_form'
  end
end

def operator_logout_report_form
  get_form_for_report(params[:saved_report], OperatorLogoutReportForm, nil)
  render_facebox_block
end

def operator_logout_report
  get_form_for_report(params[:saved_report], OperatorLogoutReportForm, params[:operator_logout_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= "Operator Logout Report"
    if valid_action_for?(params[:operator_logout_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'operator_logout_report_form', params[:emails])
    else
    params[:operator_logout_report_form] = @form.attributes if params[:operator_logout_report_form].blank? ## for saving new report while running a saved report
    @report = OperatorLogoutReport.new(@form.attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date), params[:emails])
    end      
  else
    flash.now[:error] = get_error_message
    render :action => 'operator_logout_report_form'
  end
end

def service_order_report_form
   get_form_for_report(params[:saved_report], ServiceOrderReportForm, nil)
  render_facebox_block
end

def service_order_report

  
  get_form_for_report(params[:saved_report], ServiceOrderReportForm, params[:service_order_report_form], return_empty_form=false)
  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    @report_title ||= 'Service Order Report'
    if valid_action_for?(params[:service_order_report_form])
      render_report_by_action(@form.attributes.with_indifferent_access, 'service_order_report_form', params[:emails])
    else
      params[:service_order_report_form] = @form.attributes if params[:service_order_report_form].blank? ## for saving new report while running a saved
      @report = ServiceOrderReport.new(@form.attributes, current_user)
      render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date), params[:emails])
    end
  else
    flash.now[:error] = get_error_message
    render :action => 'service_order_report_form'
  end
end

 def populate_supplementary_services_list

   service_category_id = params[:service_category_id]
  
    @services = current_company.provided_supplementary_service_options.joins(:service).where("services.service_category_id = ?",service_category_id )
    service_values = {}
    @services.map{|s| service_values[s.id] = s.custom_name}
   respond_to do |format|
     format.json { render json: {services: service_values} }
   end
 end

def vehicle_distance_utilization_report_challan_list
  get_form_for_report(params[:saved_report], VehicleDistanceUtilizationReportForm, params[:vehicle_distance_utilization_report_form], return_empty_form=false)

  if @form.blank?
    flash[:error] = "Sorry, no such report found"
    redirect_to reports_path
  elsif @form.valid?
    attributes =  params[:list] ? @form.attributes.merge(params[:list]) : @form.attributes
    @report_title ||= 'Vehicle Distance Utilization Report Challan List'
    @report = VehicleDistanceUtilizationReportChallanList.new(attributes, current_user)
    render_report(attachment_file_name(@report_title, '', @report.start_date, @report.end_date))
  else
    flash.now[:error] = get_error_message
    render :action => 'vehicle_distance_utilization_report_form'
  end
end

def new_metabase_schedule
  @pulse_config = PulseConfig.find_by_id(params["pulse_config_id"])
  @schedule_pulse =  ScheduledPulse.new(pulse_config_id: @pulse_config&.id)
end

def create_metabase_schedule
  @pulse_config = PulseConfig.find_by_id(params["scheduled_pulse"]["pulse_config_id"])
  params["scheduled_pulse"]["saved_criteria_json"] = Hash.new

  params.select{|e| e.include?("criteria") }.
         group_by{|k,v| k.split("_")[1]}.
         map{|k,v| Hash[v]}.
         map{|e|
           params["scheduled_pulse"]["saved_criteria_json"][e.values[0]] = e.values.size == 2 ? e.values[-1]
                                   : (e.values[1] == 'date_range' ? [Time.parse(e.values[2]).strftime("%Y-%m-%d"), Time.parse(e.values[3]).strftime("%Y-%m-%d")].join('~')
                                                                  : ( e.values[1] == 'this' ? [e.values[1], e.values[-1].singularize].join : e.values[1..-1].join()))
         }

  @schedule_pulse = ScheduledPulse.new(params["scheduled_pulse"])
  if @schedule_pulse.save
    flash[:notice] = "#{@schedule_pulse&.name} created successfully"
    redirect_to company_scheduled_metabase_report_saved_report_path(@pulse_config&.company_id)
  else
    render :action => 'new_metabase_schedule'
  end
end

  def fetch_customer_emails
    _customer = Company.find_by_id(params[:customer_id])
    render :json => { data: _customer.present? ? _customer.users.select{|u| u.email.present? }.map{|u| [u.id, "#{u.name} (#{u.email})"]} : [[nil, 'Select']] }
  end
private

def restrict_concurrent_reports_request
  restrict_concurrent_request 5.minutes, false, nil, reports_path, "You are already running this report." #Only restricting by controller and action currently. Not by params.
  yield
  remove_concurrent_request_lock false, nil
end

def get_layout
  @form.valid? ? 'report' : 'application'
end

def attachment_file_name(report_name, facility_name, start_date, end_date, format=nil)
  base_file_name = report_name.try(:underscorize) + '_' + facility_name.try(:underscorize).to_s + '_' + start_date.try(:to_date).to_s + '_' + end_date.try(:to_date).to_s
  base_file_name << "." + format if format.present?
  base_file_name.insert(0, "#{current_company.code.to_s}_") if current_company.try(:code).present?
  base_file_name
end

def simple_file_name(report_name, facility_name, str1, str2, format=nil)
  base_file_name = report_name.try(:underscorize) + '_' + facility_name.try(:underscorize).to_s + '_' + str1.to_s + '_' + str2.to_s
  base_file_name << "." + format if format.present?
  base_file_name
end

def check_date_range(action_to_render, params)
  if params[:criteria][:end_date].present? && params[:criteria][:start_date].present?
    if (params[:criteria][:end_date].to_date - params[:criteria][:start_date].to_date).to_i > REPORT_DATE_RANGE
     flash[:error] = "Start date and End date should not have a difference of more than 31 days"
     render :action => action_to_render
    end
  else
    flash[:error] = "Please specify start date and end date."
    render :action => action_to_render
  end
end

def get_form_for_report(saved_report_id, form_model, form_param=nil, return_empty_form=true)
  @saved_report = current_user.find_saved_report(saved_report_id.to_i) if saved_report_id.present?

  if saved_report_id.present? && @saved_report.blank? && !return_empty_form
    @form = nil
  elsif @saved_report.present?
    @form = form_model.new(ActiveSupport::JSON.decode(@saved_report.report_template))
    @report_title = @saved_report.try(:name)
  elsif form_param.present?
    @form = form_model.new(form_param) 
  else
    @form = form_model.respond_to?(:default_form) ? form_model.default_form : form_model.new
  end
end

def render_report(file_name,emails=nil)
  if @form.report_format == CSV_FORMAT
    record_array = ReportRecord.to_csv(@report.record_array, nil, @report.selected_columns)
    report_in_kb = record_array.bytesize / 1024
    report_in_kb <= Rails.application.config.shipx_report_zip_threshold_kb ? send_data(record_array, :filename => file_name + ".csv", :type => 'text/csv', :disposition => 'attachment') : 
      send_data(ReportRecord.zip_report(file_name, CSV_FORMAT, record_array), :type => 'application/zip', :filename => file_name + ".zip")
  elsif @form.report_format == XLS_FORMAT
    options = @report.respond_to?(:generate_header) ? { columns: @report.generate_header.keys,
      headers: @report.generate_header.keys.map(&:to_s).map(&:titleize),
      header_format: {weight: "bold"} } : { }
    record_array = @report.record_array.to_xls(options)
    report_in_kb = record_array.bytesize / 1024
    report_in_kb <= Rails.application.config.shipx_report_zip_threshold_kb ? send_data(record_array, filename: file_name + ".xls", type: 'application/vnd.ms-excel', :disposition => 'attachment') : 
      send_data(ReportRecord.zip_report(file_name, XLS_FORMAT, record_array), :type => 'application/zip', :filename => file_name + ".zip")
  else
    @report_data = @report.generate_report
    render :layout => 'report'
  end
end

def get_error_message
  #error_message = @form.errors.full_messages.join(', ')
  error_message = "Please fill all required fields" 
  error_message = @form.errors.full_messages.safe_join_for_html('<br/>') if @form.errors.present? && @form.errors.full_messages.join('. ').present?
end

def valid_action_for?(attrs)
  return false if attrs.blank?
  [SAVE_REPORT, SEND_REPORT].include?(attrs[:report_delivery])
end

def render_report_by_action(attrs, referer, emails=current_user.try(:email))
  return nil if attrs.blank?
  if attrs[:report_delivery] == SAVE_REPORT
    #attrs[:report_format] = HTML_FORMAT
    name = @report_title+"_#{Date.today}"
    name =  name.first(40) if name.size > 40   
    @saved_report= current_user.saved_reports.new(:report_template => ActiveSupport::JSON.encode(attrs), :referer => "reports##{referer}",
                                                  :base_report_name => @report_title, :is_public => false, :creator_company_id => current_company.try(:id),
                                                  :name => name)
    notice = @saved_report.save ? "Your report was saved successfully as #{name}" : "Could not save the report."
    redirect_to request.referer, notice: notice
  elsif attrs[:report_delivery] == SEND_REPORT
    attrs[:report_format] = CSV_FORMAT
    emails = emails if emails.present?
    #MIGRATE THIS
    Rails.logger.info("before the if statement-MailReportForUserWorker-xxxx")
    if SidekiqWorker.is_worker_active?(MailReportForUserWorker)
      Rails.logger.info("after the if statement-MailReportForUserWorker-xxxx-here the worker running MailReportForUserWorker")
      MailReportForUserWorker.perform_async(current_user.id, referer, attrs, emails)
    else
      Rails.logger.info("after the if statement-delayed job for mail report-xxxx-here the delayed job is running")
      NotificationMailer.send_later_with_options({queue: 'reports'}, :mail_report_for_user, current_user, referer.gsub!('_form', ''), attrs,emails)
    end

    # redirect_to request.referer, notice: "Report will be send to #{current_user.try(:email)}"
    redirect_to request.referer, notice: "Report will be send to #{emails}"
  end
end
end
