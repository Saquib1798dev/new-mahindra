class AddCompanyPrivilegeForSendingMessage < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "send_message_to_c", description: "Can send messages to customer", privilege_classification: nil)
  	CompanyPrivilege.create(name: "send_message_to_sp", description: "Can send messages to service provider", privilege_classification: nil)
  end

  def down
  end
end
