require 'shipx/manifest_import_helper'

class PlannerImport < BaseImport
  TRIP_ATTRS = [:id, :number, :reference_number, :manifest_date, :truck_category_id, :service_provider_id, :lane_id,
              :notes, :provided_service_option_id, :schedule_code, :procurement_type]
  CHALLAN_ATTRIBUTES = [:challan_service_provider_id, :vehicle_number, :driver_name, :driver_mobile_number, :dispatch_date]
	FIELDS = { 'reference_number'             	=> {title: 'TripReference', mandatory: true, accumulate: true},
             'number'                         => {title: 'Number', accumulate: true},
             'id'                             => {modifier: proc{|i,x,v| i.get_manifest(v['number'])},accumulate: true},
             'manifest_date'               		=> {title: 'TripDate',type: :datetime, mandatory: true, accumulate: true},
             'truck_category_id'            	=> {title: 'VehicleType', mandatory: true, modifier: proc{|i, x, v| i.get_vehicle_category_id(x)}, accumulate: true},
             'service_provider_id'          	=> {modifier: proc{|i,x,v| i.creator_company_id}},
             'creator_id'                   	=> {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'notes'									      	=> {modifier: proc{|i,x,v| x.presence || "through import (#{i.document_file_name})"}},
             'lane_id' 									    	=> {title: 'Lane', mandatory: true, modifier: proc{|i, x,v| i.get_lane_id(x)}, accumulate: true},
             'provided_service_option_id'   	=> {title: 'Service', modifier: proc{|i, x,v| i.get_service_option_id(x, v['lane_id'])}, accumulate: true},
             'schedule_code'                  => {title: 'Schedule', accumulate: true},
             'procurement_type'               => {title: 'TripType', modifier: proc{|i,x,v| i.assign_truck_type(x)},accumulate: true},
             'lr_number'                      => {title: 'LrNumber'},
             'lr_id'			 				  			    => {title: 'Lr Id', modifier: proc{|i,x,v| i.get_lr(x, v['lr_number'], v['invoice_number'], v['delivery_order_number'])}},
             'invoice_number'							    => {title: 'InvoiceNumber'},
             'delivery_order_number'	        => {title: 'DeliveryOrderNumber'},
             'challan_service_provider_id' 		=> {title: 'BA', modifier: proc{|i,x,v| i.get_vendor_id(x, x)}},
             'driver_name' 	                	=> {title: 'DriverName'},
             'vehicle_number'                 => {title: 'VehicleNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}, accumulate: true},
             'driver_mobile_number'    		  	=> {title: 'DriverMobileNumber', modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'dispatch_date'					      	=> {title: 'Dispatched Date and Time', type: :datetime}
           }
  CONFIG = { model:         Manifest, 
             type:          :transaction,
             row_modifiers: [proc {|i, v| i.assign_manifest_details(v)}],
             custom_update_action: :create_trip
           }

  def get_lane_id(lane_name)
  	return nil if lane_name.blank?
    if shipper_id.present?
  	 lanes = creator_company.lanes.where("is_operation_lane = 1 AND (shipper_id is null OR shipper_id = ?) AND name LIKE ?", shipper_id, "#{sanitize_xlsx_str(lane_name)}%")
    else
     lanes = creator_company.lanes.where("is_operation_lane = 1 AND name LIKE ?", "#{sanitize_xlsx_str(lane_name)}%")
    end 
  	lanes.size == 1 ? lanes.first.id : lanes.detect{|l| l.name.to_s.downcase == lane_name.downcase }.try(:id)
  end

  def get_manifest(number)
    return nil if number.blank?
    @manifest = Manifest.where(service_provider_id: creator_company.try(:id), number: number).try(:last)
    if @manifest.present? && !@manifest.is_generic_trip? && @manifest.can_force_add_lr? && @manifest.holds.blank? && @manifest.try(:challan).try(:holds).blank?
      return @manifest.try(:id)
    else
      return nil
    end
  end

  def assign_manifest_details(v)
    if @manifest.present?
      v['reference_number'] = @manifest.reference_number.presence || "null"
      v['truck_category_id'] = @manifest.truck_category_id
      v['lane_id'] = @manifest.lane_id
      v['manifest_date'] = @manifest.manifest_date
    end
  end

  def get_lr(id, number, invoice_number, do_number)
    return nil unless id.present? || number.present? || invoice_number.present? || do_number.present?
    lrs = []
    lrs = Lr.uncanceled.where(id: id, service_provider_id: creator_company.try(:id)) if id.present?
    lrs = Lr.uncanceled.where(number: number, service_provider_id: creator_company.try(:id)) if number.present? && lrs.blank?
    lrs = Lr.uncanceled.joins(:consignment_invoice).where(service_provider_id: creator_company.try(:id), consignment_invoices: {invoice_number: invoice_number}).select{|lr| lr.invoice_number.split(', ').uniq.count == 1} if invoice_number.present? && lrs.blank?
    lrs = Lr.uncanceled.joins(:consignment_invoice).where(service_provider_id: creator_company.try(:id), consignment_invoices: {delivery_order_number: do_number}).select{|lr| lr.delivery_order_numbers.split(', ').uniq.count == 1} if do_number.present? && lrs.blank?
    lrs = lrs.select{|lr| lr.shipper_id == shipper_id} if shipper_id.present?
    return lrs.try(:last).try(:id) if lrs.size == 1
  end

  def get_vehicle_category_id(name)
    return nil unless name.present?
    tc = TruckCategory.select{|a| a.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(name).to_s), true))}
    tc.size == 1 ? tc.first.id : tc.size > 1 ? tc.detect{|tr| tr.name.to_s.downcase == name.downcase }.try(:id) : nil
  end

  def get_vendor_id(id_or_code, name)
  	return nil if id_or_code.blank?
    creator_company.present? && creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code), name, false)
  end

  def get_service_option_id(code, lane_id)
    return creator_company.default_manifest_service_option_id(lane_id) if code.blank?
    _pso = provided_service_options.select { |ps| ps.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(code).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)) }
    _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
    return nil if _pso.size == 1 && _pso.last.try(:is_part_load_service?) #To skip PTL Trip in Import
    _pso.size == 1 ? _pso.first.id : nil
  end

  def assign_truck_type(_type)
    return nil unless _type.present?
    tt = creator_company.get_trip_types.detect{|tt| tt.downcase == _type.downcase}.presence || _type
  end

  private

  def provided_service_options
    return [] unless creator_company
    @provided_service_options ||= creator_company.provided_service_options.includes(service_option: :service)
    @provided_service_options = @provided_service_options.reject(&:is_disabled?)
  end

  def create_trip(primary_hash, data_object, live_run)
  	attrs, manifest_stops_attrs = data_object[:header].except(:missing_value_fields), []
    raise APIError.new(message: "No Valid Manifest available with this number: #{attrs['number']}", status: APIError::RecordInvalid) if attrs[:number].present? && attrs[:id].blank?
    raise APIError.new(message: "A valid Lr cannot be found", status: APIError::RecordInvalid) if attrs['lr_id'].blank?
    trip_attrs = {}
    attrs['reference_number'] = '' if attrs['reference_number'].to_s == 'null'
    attrs.each{|k,v| TRIP_ATTRS.map(&:to_s).include?(k) || CHALLAN_ATTRIBUTES.map(&:to_s).include?(k) ? trip_attrs[k] = v : nil}
    lr_attrs = [{lr_id: attrs['lr_id']}] 
  	ManifestImportHelper.create_trip_from_planner_import(trip_attrs.with_indifferent_access, [], lr_attrs, shipper, User.find_by_id(file_upload_user_id))
  end
end
