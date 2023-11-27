# == Schema Information
#
# Table name: check_list_headers
#
#  id         :integer          not null, primary key
#  name       :string(255)
#  cl_type    :string(255)
#  start_date :date
#  end_date   :date
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  status     :string(255)      default("Active")
#

module CheckListHeadersHelper

	def get_cl_type
  		["Customer Onboarding",
		 "Vendor Onboarding",
		 "Vehicle Onboarding",
		 "Vehicle dispatch",
		 "Branch Onboarding",
		 "Delivery Feedback",
		 "Gate CheckIn",
		 "Gate CheckOut",
		 "Dock In"]
	end

	def get_status
		["Active","Suspended"]
	end

	def get_response_type
		["Radio","Text","Number","Ok","Text Area","Attachment"]
	end

  def get_user_checklist(type)
  	check_list_headers = CheckListHeader.where(cl_type: type)
  	return [] if check_list_headers.blank?
  	check_list_headers.eager_load(:facility_checklists).where("facility_checklists.facility_id = ?", current_user.facility_id).presence || check_list_headers.where(company_id: current_company, is_default: true).presence || check_list_headers
  end

	def check_list_detail_link(common)
		@availabilty = current_user.get_checklists_for("Vehicle Onboarding",current_user).to_a.flatten.compact
		facebox_link_to image_tag("check_list.png", :alt => "Check List", :title => "Check List", :class => "tipsy_tag"), :url => populate_header_detail_check_list_header_path(@availabilty.first.id,common.id,common.class.name), :method => :get unless @availabilty.blank?
	end

	def check_list_vehcile_dispatch(common)
		@availabilty = current_user.get_checklists_for("Vehicle Dispatch",current_user).to_a.flatten.compact
		unless @availabilty.blank?
    		link_to "Check List", populate_header_detail_check_list_header_path(@availabilty.first.id,common.id,common.class.name),:class => "btn btn-danger btn-sm active",:role=> "button", "aria-pressed"=> "true"
		end
	end

	def show_check_list_detail_link(common)
		@show_popup = CheckListResponseHeader.show_popup(common)
		facebox_link_to image_tag("check_list.png", :alt => "View Check List", :title => "View Check List", :class => "tipsy_tag"), :url => show_header_detail_check_list_path(common.id,:type=>common.class.name), :method => :get unless @show_popup.blank?
	end

	def show_check_list_detail_presence(common)
		@show_popup = CheckListResponseHeader.show_popup(common)
	end

	def show_header_detail(common)
		header_nm = common["response_type"]
		case header_nm
		when "Vehicle"
			@vechile = Vehicle.find(common["response_type_id"])
			header_nm += " : " + @vechile.registration_number + " / " + @vechile.owners_name.to_s
		when "Challan"
			document = current_company.challans.find_by_id(common["response_type_id"]) || current_company.outgoing_lrs.find_by_id(common["response_type_id"])
		    if document.blank? && current_company.is_a?(ServiceProvider)
		      document = current_company.incoming_challans.find_by_id(common["response_type_id"]) || current_company.lrs.find_by_id(common["response_type_id"])
		    end
		    if document.present?
		    	header_nm = safe_empty_string + "Challan# : #{document.number} " + safe_br + " Summary : #{document.request.origin} - #{document.request.destination} " + safe_br + "Vehicle # : #{document.vehicle_number}"
		    end
		when "Event"
			event = Event.find(common["response_type_id"])
			header_nm = case
			when event&.event_type == Event::DOCK_OUT then "Dock Out"
		    when event&.event_type == Event::DOCKED   then "Dock In"
		    when event&.event_type == Event::GENERAL && event&.is_gate_out_event? then "Gate CheckOut"
		    else
		    end
		else
		end
		header_nm
	end

end
