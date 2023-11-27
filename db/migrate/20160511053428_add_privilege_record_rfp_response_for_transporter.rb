class AddPrivilegeRecordRfpResponseForTransporter < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: 'record_rfp_response_for_transporter',
                            description: 'Can Record RFP response for transporter',
                            privilege_classification: "RFP")
  end

  def down
    CompanyPrivilege.find_by_name('record_rfp_response_for_transporter').try(:delete)
  end
end
