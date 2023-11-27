class TroubleShooterPrivilege < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "trouble_shooter_privilege", description: "Trouble Shooter Privilege", privilege_classification: "Consignments")
  end

  def down
  	CompanyPrivilege.find_by_name('trouble_shooter_privilege').try(:destroy)
  end
end
