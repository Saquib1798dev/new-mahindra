require 'shipx/consignment_import_helper'

class ConsolidateConsignment < BaseImport
  FIELDS = { 'consolidate'               => {title: 'Consolidate', mandatory: true, type: :boolean},
             'creator_id'                => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'shipper_id'                => {title: 'Shipper', modifier: proc{|i,x,v| i.get_shipper_id(x)}},
             'service_provider_id'       => {title: 'ServiceProvider', modifier: proc{|i,x,v| i.get_service_provider_id(x)}},
             'created_through_message'   => {modifier: proc{|i,x,v| "through import (#{i.document_file_name})"}},
             'is_draft'                  => {title: 'IsDraft', type: :boolean},
             'consignment_number'        => {title: 'ConsignmentNumber', type: :sting, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_company_id'      => {title: 'ConsignorCompanyId', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_company_name'    => {title: 'ConsignorCompanyName', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_company_code'    => {title: 'ConsignorCompanyCode', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_facility_name'   => {title: 'ConsignorFacilityName', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_facility_code'   => {title: 'ConsignorFacilityCode', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_address_line1'   => {title: 'ConsignorAddressLine1'},
             'consignor_address_line2'   => {title: 'ConsignorAddressLine2'},
             'consignor_city'            => {title: 'ConsignorCity', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_state'           => {title: 'ConsignorState', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_pin'             => {title: 'ConsignorPin', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_contact_name'    => {title: 'ConsignorContactName', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignor_phone'           => {title: 'ConsignorPhone', :modifier=>proc{|i,x,v| i.normalize_phone(x)}},
             'consignee_company_id'      => {title: 'ConsigneeCompanyId', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_company_name'    => {title: 'ConsigneeCompanyName', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_company_code'    => {title: 'ConsigneeCompanyCode', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_facility_name'   => {title: 'ConsigneeFacilityName', type: :string},
             'consignee_facility_code'   => {title: 'ConsigneeFacilityCode', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_address_line1'   => {title: 'ConsigneeAddressLine1'},
             'consignee_address_line2'   => {title: 'ConsigneeAddressLine2'},
             'consignee_city'            => {title: 'ConsigneeCity', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_state'           => {title: 'ConsigneeState', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_pin'             => {title: 'ConsigneePin', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_contact_name'    => {title: 'ConsigneeContactName', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'consignee_phone'           => {title: 'ConsigneePhone', :modifier=>proc{|i,x,v| i.normalize_phone(x)}},
             'reference_number_1'        => {title: 'Ref 1', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'reference_number_2'        => {title: 'Ref 2', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'service_option'            => {title: 'Service Option', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'ready_for_pickup_at'       => {title: 'ReadyForPickupAt', type: :datetime},
             'truck_category'            => {title: 'TruckCategory', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'reference_number'          => {title: 'ReferenceNumber', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'delivery_number'           => {title: 'DeliveryNumber', mandatory: true, type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'product_id'                => {title: 'ProductId', type: :integer, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'product_display_name'      => {title: 'ProductDisplayName', type: :string},
             'product_name'              => {title: 'ProductName', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank? }},
             'units'                     => {title: 'Units', type: :integer, :greater_than => 0, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'unit_type'                 => {title: 'UnitType', type: :string},
             'length'                    => {title: 'Length', type: :decimal},
             'width'                     => {title: 'Width', type: :decimal},
             'height'                    => {title: 'Height', type: :decimal},
             'content_weight'            => {title: 'Weight', type: :float},
             'uom'                       => {title: 'UOM', type: :string},
             'content_billable_weight'   => {title: 'BillableWeight', type: :float},
             'content_weight_measure'    => {title: 'WeightMeasure', type: :string, modifier: proc{|i,x,v| i.get_weight_uom(x)}},
             'special_service_name'      => {title: 'SpecialService', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'invoice_number'            => {title: 'InvoiceNumber', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'invoice_date'              => {title: 'InvoiceDate', type: :date},
             'invoice_value'             => {title: 'InvoiceValue', type: :float},
             'cod_amount'                => {title: 'CODAmount', type: :float},
             'pickable_units'            => {title: 'PickableUnits', type: :float},
             'invoice_weight'            => {title: 'InvoiceWeight', type: :float},
             'invoice_billable_weight'   => {title: 'InvoiceBillableWeight', type: :float},
             'invoice_weight_measure'    => {title: 'InvoiceWeightMeasure', type: :string},
             'eway_bill_number'          => {title: 'EwayBillNumber', type: :string},
             'eway_bill_expiry_date'     => {title: 'EwayBillExpiryDate', type: :date},
             'consolidate_eway_bill_number'=> {title: 'ConsolidateEwayBillNumber', type: :string},
             'added_by'                  => {modifier: proc{|i,x,v| "manual"}},
             'vehicle_number'            => {title: 'VehicleNumber', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x).try(:upcase) unless x.blank?}},
             'driver_name'               => {title: 'DriverName'},
             'driver1_id'                => {title: 'DriverMobileNumber', modifier: proc{|i, x, v| i.get_driver_id(x, v)}},
             'payment_mode'              => {title: 'Payment Mode', modifier: proc{|i,x,v| i.get_payment_mode(x)}},
             'slot_date'                 => {title: 'Slot Date', type: :date},
             'slot_name'                 => {title: 'Slot Name'},
             'slot_company_code'         => {title: 'Slot Company Code'},
             'consignment_type'          => {title: 'Consignment Type', submodel: 'transport_order_extension',modifier: proc{|i,x,v| i.get_consignment_type(x)}},
             'risk_at'                   => {title: 'Risk', submodel: 'transport_order_extension',modifier: proc{|i,x,v| x.to_s.downcase}}
            }

  CONFIG = { model:         Lr, 
             type:          :transaction, 
             custom_update_action: :create_draft_consignment
           }


  def get_weight_uom(in_value)
    Request::ROAD_WEIGHT_MEASURES.detect { |wm| wm.downcase == in_value.try(:downcase) }
  end

  def get_payment_mode(in_value)
    return Lr::TO_BILL if in_value.blank?
    Lr::PAYMENT_MODE.detect { |pm| pm.downcase == in_value.try(:downcase).try(:underscorize) }
  end

  def get_service_provider_id(sp_str)
    if sp_str.present?
       ServiceProvider.where("id = ? OR code = ?", sp_str, sp_str).first.try(:id).presence || Company.find_like(sp_str, VENDOR).first.try(:id)
    else
       return service_provider if service_provider.present?
       current_company = User.find_by_id(file_upload_user_id).try(:company)
       current_company.is_a?(ServiceProvider) ? current_company.try(:id) : nil
    end
  end

  def get_shipper_id(sh_str)
    if sh_str.present?
       Shipper.where("id = ? OR code = ?", sh_str, sh_str).first.try(:id).presence || Company.find_like(sh_str, VENDOR).first.try(:id)
    else
       return shipper_id if shipper_id.present?
       current_company = User.find_by_id(file_upload_user_id).try(:company)
       current_company.is_a?(Shipper) ? current_company.try(:id) : nil
    end
  end

  def get_consignment_type(type=nil)
    return nil if type.blank?
    types = CategoryCode.where(:category=> 'ConsignmentType', :company_id=> [creator_company.id, nil])
    types = types.select{|a| a.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(type).to_s), true))}
    types.size == 1 ? types.first.name : nil
  end

  def get_driver_id(mobile_number, record=nil)
    return nil if mobile_number.blank?
    mobile_number, driver_name = normalize_phone(mobile_number), record['driver_name']
    d = Driver.where("company_id is null AND mobile_number = ?", mobile_number).last
    d = Driver.create(name: driver_name, mobile_number: mobile_number) if d.blank? && TranstechHelper.valid_mobile_number?(mobile_number) && driver_name.present?
    raise APIError.new(message: "Driver Number is Invalid", status: APIError::RecordInvalid) if d.blank? && record['vehicle_number'].present?
    d.try(:id)
  end

  def create_draft_consignment(primary_hash, data_object, live_run)
    attrs = data_object[:header].except(:missing_value_fields)
    ##Consignment Contents:
    attrs['consignment_contents'] = Hash.new
    attrs['consignment_contents']['consignment_content'] = Hash.new
    attrs['consignment_contents']['consignment_content']['reference_number'] = attrs['reference_number']
    attrs['consignment_contents']['consignment_content']['delivery_number'] = attrs['delivery_number']
    attrs['consignment_contents']['consignment_content']['product_name'] = attrs['product_name']
    attrs['consignment_contents']['consignment_content']['product_display_name'] = attrs['product_display_name']
    attrs['consignment_contents']['consignment_content']['units'] = attrs['units']
    attrs['consignment_contents']['consignment_content']['unit_type'] = attrs['unit_type']
    attrs['consignment_contents']['consignment_content']['weight'] = attrs['content_weight'] 
    attrs['consignment_contents']['consignment_content']['billable_weight'] = attrs['content_billable_weight']
    attrs['consignment_contents']['consignment_content']['weight_measure'] = attrs['content_weight_measure']
    attrs['consignment_contents']['consignment_content']['length'] = attrs['length']
    attrs['consignment_contents']['consignment_content']['width'] = attrs['width']
    attrs['consignment_contents']['consignment_content']['height'] = attrs['height']
    attrs['consignment_contents']['consignment_content']['uom'] = attrs['uom']

    ##Special Service
    if attrs['special_service_name'].present?
      attrs['consignment_special_services'] = Hash.new
      attrs['consignment_special_services']['consignment_special_service'] = attrs['special_service_name']
    end
    ##Consignment Invoices:
    attrs['consignment_invoices'] = Hash.new
    attrs['consignment_invoices']['consignment_invoice'] = Hash.new
    attrs['consignment_invoices']['consignment_invoice']['delivery_number'] = attrs['delivery_number']
    attrs['consignment_invoices']['consignment_invoice']['invoice_number'] = attrs['invoice_number']
    attrs['consignment_invoices']['consignment_invoice']['invoice_date'] = attrs['invoice_date'].present? ? attrs['invoice_date'] : (attrs['ready_for_pickup_at'].present? ? attrs['ready_for_pickup_at'] : Time.now )
    attrs['consignment_invoices']['consignment_invoice']['invoice_value'] = attrs['invoice_value']
    attrs['consignment_invoices']['consignment_invoice']['pickable_units'] = attrs['pickable_units']
    attrs['consignment_invoices']['consignment_invoice']['cod_amount'] = attrs['cod_amount']
    attrs['consignment_invoices']['consignment_invoice']['weight'] = attrs['invoice_weight']
    attrs['consignment_invoices']['consignment_invoice']['weight_measure'] = attrs['invoice_weight_measure']
    attrs['consignment_invoices']['consignment_invoice']['billable_weight'] = attrs['invoice_billable_weight']
    attrs['consignment_invoices']['consignment_invoice']['eway_bill_number'] = attrs['eway_bill_number']
    attrs['consignment_invoices']['consignment_invoice']['eway_bill_expiry_date'] = attrs['eway_bill_expiry_date']
    attrs['consignment_invoices']['consignment_invoice']['consolidate_eway_bill_number'] = attrs['consolidate_eway_bill_number']
    attrs['consignment_invoices']['consignment_invoice']['added_by'] = attrs['added_by']

    current_company = User.find(attrs['creator_id']).try(:company)
    attrs['shipper_id'] = current_company.try(:id) if attrs['shipper_id'].blank? && current_company.is_a?(Shipper)
    current_company = current_company.is_a?(Shipper) ? ConsignmentImportHelper.get_service_provider_company(attrs, current_company) : current_company
    ConsignmentImportHelper.consolidate_consignments_from_import(attrs, current_company)
  end

end
