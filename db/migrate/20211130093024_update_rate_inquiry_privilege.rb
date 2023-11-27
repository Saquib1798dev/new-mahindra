class UpdateRateInquiryPrivilege < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: "can_inquire_rate", description: "Can Inquire Rate", privilege_classification: "Others").last
    cp.update_attributes(privilege_classification: nil) if cp.present?
  end

  def down
  end
end
