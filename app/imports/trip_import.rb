class TripImport < BaseImport
	FIELDS = { 'reference_number'             	=> {title: 'TripReference', mandatory: true},
             'manifest_date'               		=> {title: 'TripDate',type: :datetime, mandatory: true},
             'truck_category_id'            	=> {title: 'VehicleType', mandatory: true, modifier: proc{|i, x, v| i.get_vehicle_category_id(x)}},
             'vehicle_number'               	=> {title: 'VehicleNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'service_provider_id'          	=> {modifier: proc{|i,x,v| i.creator_company_id}},
             'creator_id'                   	=> {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'notes'									      	=> {modifier: proc{|i,x,v| x.presence || "through import (#{i.document_file_name})"}},
             'lane_id' 									    	=> {title: 'Lane', mandatory: true, modifier: proc{|i, x,v| i.get_lane_id(x)}},
             'provided_service_option_id'   	=> {title: 'Service', modifier: proc{|i, x,v| i.get_service_option_id(x, v['lane_id'])}},
             'schedule_code'                  => {title: 'Schedule'},
             'manifest_stops' 						  	=> {title: 'Stops'},
             'lr1_number'			 				  			=> {title: 'ForwardLRNumber'},
             'lr1_invoice_number'							=> {title: 'ForwardLRInvoiceNumber'},
             'lr1_provided_service_option_id'	=> {title: 'ForwardLRService'},
             'lr1_consignor_facility_name'		=> {title: 'ForwardLROriginStop'},
             'lr1_consignee_facility_name'		=> {title: 'ForwardLRDestinationStop'},
             'lr1_product_display_name' 			=> {title: 'ForwardLRProductDisplayName'},
             'lr1_weight'                   	=> {title: 'ForwardLRWeight'},
             'lr1_weight_measure'           	=> {title: 'ForwardLRWeightUOM', modifier: proc{|i,x,v| i.get_weight_uom(x)}},
             'lr1_product_id'           			=> {title: 'ForwardLRProduct', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'lr1_unit_type'            			=> {title: 'ForwardLRProductUOM', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'lr1_units'		            		  => {title: 'ForwardLRQuantity', type: :integer, :greater_than => 0, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'lr2_number'			 							  => {title: 'ReturnLRNumber'},
             'lr2_invoice_number'						  => {title: 'ReturnLRInvoiceNumber'},
             'lr2_provided_service_option_id' => {title: 'ReturnLRService'},
             'lr2_consignor_facility_name'		=> {title: 'ReturnLROriginStop'},
             'lr2_consignee_facility_name'		=> {title: 'ReturnLRDestinationStop'},
             'lr2_product_display_name'  			=> {title: 'ReturnLRProductDisplayName'},
             'lr2_weight'                   	=> {title: 'ReturnLRWeight'},
             'lr2_weight_measure'           	=> {title: 'ReturnLRWeightUOM', modifier: proc{|i,x,v| i.get_weight_uom(x)}},
             'lr2_product_id'            			=> {title: 'ReturnLRProduct', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'lr2_unit_type'             			=> {title: 'ReturnLRProductUOM', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'lr2_units'		              		=> {title: 'ReturnLRQuantity', type: :integer, :greater_than => 0, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'challan_service_provider_id' 		=> {title: 'BA', modifier: proc{|i,x,v| i.get_vendor_id(x, x)}},
             'driver_name' 	                	=> {title: 'DriverName'},
             'driver_mobile_number'    		  	=> {title: 'DriverMobileNumber', modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'dispatch_date'					      	=> {title: 'Dispatched Date and Time', type: :datetime},
             'procurement_type'               => {title: 'TripType', modifier: proc{|i,x,v| i.assign_truck_type(x)}},
             'procurement_notes'              => {title: 'ProcurementNotes'},
           }
  CONFIG = { model:         Manifest, 
             type:          :transaction,
             custom_update_action: :create_trip
           }

  def get_lane_id(lane_name)
  	return nil if lane_name.blank?
  	lanes = creator_company.lanes.where("is_operation_lane = 1 AND (shipper_id is null OR shipper_id = ?) AND coordinate_pairs.name LIKE ?", shipper_id, "#{sanitize_xlsx_str(lane_name)}%")
  	lanes.size == 1 ? lanes.first.id : lanes.detect{|l| l.name.to_s.downcase == lane_name.downcase }.try(:id)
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

  def get_weight_uom(in_value)
    Request::ROAD_WEIGHT_MEASURES.detect { |wm| wm.downcase == in_value.try(:downcase) }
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
  	sanitize_xlsx_str(attrs['manifest_stops']).try(:split, ",").to_a.each_with_index { |key,index| manifest_stops_attrs << { facility_id: key} }
  	attrs.delete_if{|k,v| ['manifest_stops'].include?(k)}
  	trip_attrs, lr1_attr, lr2_attr = [{},{},{is_return_lr: true}].map(&:with_indifferent_access)
  	attrs.each{|k,v|_prefix, _suffix  = k.split('_', 2); _prefix == "lr1" ? (lr1_attr[_suffix] = v) : _prefix == "lr2" ? (lr2_attr[_suffix] = v) : (trip_attrs[k] = v)}
  	ManifestImportHelper.create_trip_from_import(trip_attrs, manifest_stops_attrs, [lr1_attr, lr2_attr], shipper, User.find_by_id(file_upload_user_id))
  end
end
