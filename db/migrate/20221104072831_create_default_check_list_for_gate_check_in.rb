class CreateDefaultCheckListForGateCheckIn < ActiveRecord::Migration
  def up
    cl_header = CheckListHeader.find_by_name_and_cl_type("Gate CheckIn Default Checklist ", "Gate CheckIn")
    cl_header = CheckListHeader.create(name: "Gate CheckIn Default Checklist ", cl_type: "Gate CheckIn", start_date: Time.now, end_date: Time.now + 5.year, status: "Active", is_default: true) unless cl_header.present?

    cl_detail = CheckListHeaderDetail.create(check_list_header_id: cl_header.id, question: "Empty?", response_type: "Radio", status: "Active", type_option: "Yes,No")
    cl_detail = CheckListHeaderDetail.create(check_list_header_id: cl_header.id, question: "Odometer Reading", response_type: "Text", status: "Active")
    cl_detail = CheckListHeaderDetail.create(check_list_header_id: cl_header.id, question: "License Valid?", response_type: "Radio", status: "Active", type_option: "Yes,No", acceptable_values: "Yes", default_type_option: "Yes")
  end

  def down  
    cl_header = CheckListHeader.find_by_name_and_cl_type("Gate CheckIn Default Checklist ", "Gate CheckIn")
    cl_header.destroy if cl_header.present?
  end
end



