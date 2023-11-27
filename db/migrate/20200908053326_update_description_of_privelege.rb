class UpdateDescriptionOfPrivelege < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.where(name:"reassign_transporter", description: "Can reassign transporter").last
  	cp.update_attributes!(description: "Can reassign transporter/Reject booking") if cp.present?
  end

  def down
  	cp = CompanyPrivilege.where(name:"reassign_transporter", description: "Can reassign transporter/Reject booking").last
  	cp.update_attributes!(description: "Can reassign transporter") if cp.present?
  end
end
