#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

ProcurementRequest.all.each do |request|
  requestable = request.requestable
  if requestable.is_a?(Manifest)
    consignor_consignee_array = requestable.lrs.map { |lr| [lr.consignor_company_id, lr.consignor_address_id,  lr.consignee_company_id, lr.consignee_address_id] }
    consignor_company_array = consignor_consignee_array.map { |a| a[0] }.uniq
    consignor_company_id = consignor_company_array.size == 1 ? consignor_company_array.first : nil

    consignor_address_array = consignor_consignee_array.map { |a| a[1] }.uniq
    consignor_address_id = consignor_address_array.size == 1 ? consignor_address_array.first : requestable.origin_facility_id

    consignee_company_array = consignor_consignee_array.map { |a| a[2] }.uniq
    consignee_company_id = consignee_company_array.size == 1 ? consignee_company_array.first : nil

    consignee_address_array = consignor_consignee_array.map { |a| a[3] }.uniq
    consignee_address_id = consignee_address_array.size == 1 ? consignee_address_array.first : requestable.final_destination_facility_id
  elsif requestable.is_a?(Lr)
    consignor_company_id = requestable.consignor_company_id
    consignee_company_id = requestable.consignee_company_id
    consignor_address_id = requestable.consignor_address_id
    consignee_address_id = requestable.consignee_address_id
  else
    puts "Can not update procurement request: #{request.id}"
	next
  end
  Request.transaction do
    request.update_attributes(:origin_facility_id => consignor_address_id,
    		                  :destination_facility_id => consignee_address_id,
		                      :consignor_company_id => consignor_company_id,
		                      :consignee_company_id => consignee_company_id)
	if request.challan.present?
	  request.challan.update_attributes(:consignor_address_id => consignor_address_id,
			                            :consignee_address_id => consignee_address_id,
										:consignor_company_id => consignor_company_id,
										:consignee_company_id => consignee_company_id)
	end
	puts "Updated for request #{request.id}"
  end
end

