#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
records = SavedReport.all.group_by { |r| "#{r.base_report_name} #{r.creator_company_id} #{r.periodicity}" }
unique_records = []
dup_records = []
hash_record = Hash.new
(records.keys).each do |i|
	index = records.keys.index(i)
	count = records[i].count
	if count <= 1
	else
		report_template_keys = []
		report_template_values = []	
		count.times do |j|
			b = ActiveSupport::JSON.decode(records.values[index][j]["report_template"])
			c = b.delete("selected_columns")
			report_template_keys << b.keys
			report_template_values << b.values
		end
		temp_count = report_template_keys.count
			temp_count.times do |l|
			temp_record = []
			record =[]
				((l+1)..temp_count).each do |m|
				if !report_template_keys[m].blank?
				 if  report_template_keys[l] == report_template_keys[m] and report_template_values[m] == report_template_values[m]
					 report_template_keys[l] = []
					 report_template_values[l] = []
					 temp_record << ((records.values[index][l]["id"].to_s) + " - " + records.values[index][l]["name"]) and temp_record << (records.values[index][m]["id"].to_s) + " - " + records.values[index][l]["name"] unless unique_records.include?(records.values[index][l]["id"])
					 dup_records << i
					 hash_record.store(i, ([] << temp_record << hash_record[i])) if hash_record.include?(i)
					 hash_record.store(i, temp_record) unless hash_record.include?(i)
					 else
				 end
				end
			end
			unique_records << temp_record
		end
	end
end
puts hash_record