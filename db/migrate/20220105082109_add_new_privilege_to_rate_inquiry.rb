class AddNewPrivilegeToRateInquiry < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: "can_inquire_rate", description: "Can Inquire Rate").last
    cp.update_attributes(description: "Can Inquire Sell Side Rate") if cp.present?
    CompanyPrivilege.create(name: "can_inquire_buy_side_rate", description: "Can Inquire Buy Side Rate")  unless CompanyPrivilege.where(name: "can_inquire_buy_side_rate", description: "Can Inquire Buy Side Rate").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_inquire_buy_side_rate", description: "Can Inquire Buy Side Rate")
    cp.map(&:destroy) if cp.present?
  end
end
