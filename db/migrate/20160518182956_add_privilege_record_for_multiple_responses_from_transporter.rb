class AddPrivilegeRecordForMultipleResponsesFromTransporter < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: 'multiple_responses_from_transporter',
                            description: 'Can provide multiple responses to an RFP',
                            privilege_classification: "RFP")

  end

  def down
    CompanyPrivilege.find_by_name('multiple_responses_from_transporter').try(:delete)
  end
end
