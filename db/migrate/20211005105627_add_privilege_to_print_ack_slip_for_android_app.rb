class AddPrivilegeToPrintAckSlipForAndroidApp < ActiveRecord::Migration
   def up
    CompanyPrivilege.create(name: "print_acknowledgement_slip",description: "Can Print Acknowledgement Slip", privilege_classification: "App Views") unless CompanyPrivilege.find_by_name("print_acknowledgement_slip").present?
  end

  def down
    CompanyPrivilege.find_all_by_name(["print_acknowledgement_slip"] ).map(&:destroy)
  end
end
