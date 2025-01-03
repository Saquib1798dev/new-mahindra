require 'shipx/consignment_import_helper'

class AssignInvoice < BaseImport
  FIELDS = { 'consignment_number'        => {title: 'ConsignmentNumber', type: :string},
             'creator_id'                => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'shipper_id'                => {modifier: proc{|i,x,v| i.shipper_id}},
             'created_through_message'   => {modifier: proc{|i,x,v| "through import (#{i.document_file_name})"}},
             'delivery_number'           => {title: 'DeliveryNumber', type: :string, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'invoice_number'            => {title: 'InvoiceNumber', mandatory: true, type: :string, line: true, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank?}},
             'invoice_date'              => {title: 'InvoiceDate', type: :date, line: true},
             'invoice_value'             => {title: 'InvoiceValue', line: true},
             'cod_amount'                => {title: 'CODAmount', type: :float, line: true},
             'weight'                    => {title: 'Weight', type: :float, line: true},
             'weight_measure'            => {title: 'WeightMeasure', type: :string, line: true},
             'billable_weight'           => {title: 'BillableWeight', type: :float, line: true},
             'pickable_units'            => {title: 'PickableUnits', type: :float, line: true},
             'eway_bill_number'          => {title: 'EwayBillNumber', type: :string,line: true},
             'eway_bill_expiry_date'     => {title: 'EwayBillExpiryDate', type: :date,line: true},
             'consolidate_eway_bill_number'=> {title: 'ConsolidateEwayBillNumber', type: :string,line: true},
             'added_by'                  => {modifier: proc{|i,x,v| "manual"},line: true}
           }

  CONFIG = { model:                 Lr, 
             type:                  :transaction, 
             custom_update_action:  :assign_invoices
           }

  def assign_invoices(primary_hash, data_object, live_run)
    #if data_object[:header]["consignment_number"].present?
     # id = Lr.where(number: data_object[:header]["consignment_number"]).first.try(:id)
    #else
     # id = LrContent.where(delivery_order_number: data_object[:header]["delivery_number"]).first.try(:lr_id)
    #end

    #lr=Lr.where(id: id).first
    #raise APIError.new(message: 'Cannot Edit , Lr has already Dispatched ', status: APIError::RecordInvalid) if (lr.status=="Dispatched" || lr.status=="Delivered")

    attrs = data_object[:header].except(:missing_value_fields)
    current_company = User.find_by_id(attrs['creator_id']).try(:company)
    attrs[:consignment_invoices] = { consignment_invoice: [] }
    data_object[:lines].each do |line_hash|
      attrs[:consignment_invoices][:consignment_invoice] << line_hash.except(:missing_value_fields).merge({ 'delivery_number' => attrs['delivery_number'] })
    end
    ConsignmentImportHelper.assign_invoices_from_import(attrs, current_company)
  end

end
