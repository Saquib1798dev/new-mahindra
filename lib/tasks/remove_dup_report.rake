desc "Removing Duplicate Reports"
task :remove_dup_report => :environment do
	
	# First Way

	unique_reports = SavedReport.all.index_by {|r| [r.name, r.referer, r.base_report_name, r.report_template, r.creator_company_id, r.is_public, r.creator_id, r.updater_id, r.privilege_group_id, r.periodicity, r.send_to, r.privilege_group_list, r.subscribed_users_list] }.values.map { |h| [h.id, h.base_report_name,h.creator_company_id] }
	# Print only unique records
	puts unique_reports

	# Second Way

	# Create an empty array to store all save report and corresponding report template
	report_all = [] 
	SavedReport.all.each do |number|
		a = SavedReport.find_by_id(number).as_json
		b = ActiveSupport::JSON.decode(SavedReport.find_by_id(number).report_template)
		report_all << a.merge(b)
	end
	# Create an empty array to store duplicate index number and corresponding matched index value
	non_duplicate_report = []
	non_duplicate_report1 = []
	dup_report_ids = []
	report_all.count.times do |i|
		((i+1)..report_all.count-1).each do |j|     
			if report_all[i]["saved_report"]["name"]  == report_all[j]["saved_report"]["name"] and report_all[i]["saved_report"]["name"]  == report_all[j]["saved_report"]["name"] and report_all[i]["saved_report"]["referer"]  == report_all[j]["saved_report"]["referer"] and report_all[i]["saved_report"]["base_report_name"]  == report_all[j]["saved_report"]["base_report_name"] and report_all[i]["saved_report"]["creator_company_id"]  == report_all[j]["saved_report"]["creator_company_id"] and report_all[i]["saved_report"]["is_public"]  == report_all[j]["saved_report"]["is_public"] and report_all[i]["saved_report"]["creator_id"]  == report_all[j]["saved_report"]["creator_id"] and report_all[i]["saved_report"]["updater_id"]  == report_all[j]["saved_report"]["updater_id"] and report_all[i]["saved_report"]["privilege_group_id"]  == report_all[j]["saved_report"]["privilege_group_id"] and report_all[i]["saved_report"]["periodicity"]  == report_all[j]["saved_report"]["periodicity"] and report_all[i]["saved_report"]["send_to"]  == report_all[j]["saved_report"]["send_to"] and report_all[i]["shipper_id"]  == report_all[j]["shipper_id"] and  report_all[i]["consignor_facility_name"]  == report_all[j]["consignor_facility_name"] and report_all[i]["consignor_address_id"]  == report_all[j]["consignor_address_id"] and report_all[i]["consignor_company_id"]  == report_all[j]["consignor_company_id"] and report_all[i]["current_company_id"]  == report_all[j]["current_company_id"] and report_all[i]["pickup_branch"]  == report_all[j]["pickup_branch"] and report_all[i]["current_location"]  == report_all[j]["current_location"] and report_all[i]["consignee_facility_name"]  == report_all[j]["consignee_facility_name"] and report_all[i]["consignee_address_id"]  == report_all[j]["consignee_address_id"] and report_all[i]["consignee_company_id"]  == report_all[j]["consignee_company_id"] and report_all[i]["delivery_branch"]  == report_all[j]["delivery_branch"] and report_all[i]["date_type"]  == report_all[j]["date_type"] and report_all[i]["date_range_type"]  == report_all[j]["date_range_type"] and report_all[i]["ref1"]  == report_all[j]["ref1"] and report_all[i]["created_consignments"]  == report_all[j]["created_consignments"] and report_all[i]["dispatched_consignments"]  == report_all[j]["dispatched_consignments"] and report_all[i]["delivered_consignments"]  == report_all[j]["delivered_consignments"] and report_all[i]["lost_consignments"]  == report_all[j]["lost_consignments"] and report_all[i]["unclaimed_consignments"]  == report_all[j]["unclaimed_consignments"] and report_all[i]["request_rto"]  == report_all[j]["request_rto"] and report_all[i]["rto"]  == report_all[j]["rto"] and report_all[i]["canceled"]  == report_all[j]["canceled"] and report_all[i]["split"]  == report_all[j]["split"] and report_all[i]["provided_service_option_id"]  == report_all[j]["provided_service_option_id"] and report_all[i]["ref2"]  == report_all[j]["ref2"] and report_all[i]["invoice_status"]  == report_all[j]["invoice_status"] and report_all[i]["delivery_status"]  == report_all[j]["delivery_status"] and report_all[i]["pod_status"]  == report_all[j]["pod_status"] and report_all[i]["reason_for_delay_code_id"]  == report_all[j]["reason_for_delay_code_id"] and report_all[i]["report_format"]  == report_all[j]["report_format"] 
				# non_duplicate_report is a duplicate index number
				non_duplicate_report  << report_all[j]["saved_report"]["id"] and non_duplicate_report1 << report_all[i]["saved_report"]["id"] and dup_report_ids << report_all[j]["saved_report"]["id"] unless non_duplicate_report.include?(j)
			end
		end
	end
	puts "Duplicate ids #{dup_report_ids}"
	puts non_duplicate_report
	puts non_duplicate_report1
end

