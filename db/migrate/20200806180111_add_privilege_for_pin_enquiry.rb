class AddPrivilegeForPinEnquiry < ActiveRecord::Migration
  def up
     CompanyPrivilege.create(name: "pincode_enquiry", description: "Can Enquire Regions By PinCode (M)", privilege_classification: "Mobile - Browser") unless CompanyPrivilege.where(name: "pincode_enquiry", description: "Can Enquire Regions By PinCode (M)", privilege_classification: "Mobile - Browser").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "pincode_enquiry", description: "Can Enquire Regions By PinCode (M)", privilege_classification: "Mobile - Browser")
    cp.map(&:destroy) if cp.present?
  end
end
