class CreateShipxAdminUser < ActiveRecord::Migration
  def self.up
    shipx_admin = User.new(:login => 'shipx_admin',
                           :crypted_password => "a5c8d842764bbd2c89ea99c03cc0f7feca026f16", # xh4ftc
                           :email => 'contact@transtechindia.com',
                           :name => 'Shipx Admin',
                           :company_id => Company.transtech.id,
                           :facility_id => Company.transtech.primary_facility.id)
    shipx_admin.is_management = true
    shipx_admin.save!
  end

  def self.down
    User.find_by_login("shipx_admin").andand.destroy
  end
end
