require 'shipx/consignment_import_helper'

class LrEventImport < BaseImport
  FIELDS = { 'number'                   	=> {title: 'LRNumber', mandatory: true, primary: true, modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
  					 'service_provider_id'        => {modifier: proc{|i,x,v| i.service_provider.try(:id)}},
  					 'creator_id'   			      	=> {modifier: proc{|i,x,v| i.file_upload_user_id}},
  					 'event_type'  				      	=> {title: 'Event Type', modifier: proc{|i,x,v| i.event_type_validation(x)}},
		         'occurred_at'   			      	=> {title: 'Event Time', modifier: proc{|i,x,v| v['occurred_at'].presence || Time.now }, type: :datetime},
		         'event_location'   		      => {title: 'Event Location', modifier: proc{|i,x,v| v['event_location'].presence || User.find_by_id(i.file_upload_user_id).try(:facility).try(:name)}},
             'description'					      => {title: 'Notes'},
             'operational_reason_code_id' => {title: 'Reason Code', modifier: proc{|i,x,v| i.operational_reason_code_id(x,v['event_type'])} }
		        }

  CONFIG = { model: Lr, type: :transaction, custom_update_action: :create_event }

  def create_event(primary_hash, data_object, live_run)
    attrs = data_object[:header].except(:missing_value_fields)
    current_user = User.find_by_id(attrs['creator_id'])
    ConsignmentImportHelper.create_event_from_import(attrs, current_user)
  end

  def event_type_validation(event_type)
  	return nil if event_type.blank?
    pod_copy_received_for_invoicing = ["pod copy received for invoicing", "pod_copy_received_for_invoicing"]
  	epod_copy_verified = ["epod copy verified", "epod_copy_verified"]
    pod_dispatch_to_commercial = ["pod dispatch to commercial", "pod dispatched to commercial", "pod_dispatch_to_commercial", "pod_dispatched_to_commercial"]
    operational = ["operational"]
    pod_copy_received = ["pod copy received","pod_copy_received"]
    if pod_copy_received_for_invoicing.include?(sanitize_xlsx_str(event_type).to_s.downcase)
      Event::POD_COPY_RECEIVED_FOR_INVOICING 
    elsif epod_copy_verified.include?(sanitize_xlsx_str(event_type).to_s.downcase)
      Event::EPOD_COPY_VERIFIED
    elsif pod_dispatch_to_commercial.include?(sanitize_xlsx_str(event_type).to_s.downcase)
      Event::POD_DISPATCH_TO_COMMERCIAL
    elsif operational.include?(sanitize_xlsx_str(event_type).to_s.downcase)
      Event::OPERATIONAL
    elsif pod_copy_received.include?(sanitize_xlsx_str(event_type).to_s.downcase)
      Event::POD_COPY_RECEIVED
    end
  end

  def operational_reason_code_id(name,event_type)
    return nil if name.blank? || event_type != "OPERATIONAL"
    CategoryCode.code_objects_for("OperationalEventReason", creator_company.try(:id)).detect{|cc| cc.name.upcase == name.upcase }.try(:id)
  end

end
