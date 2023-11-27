class CreateDepsIncidents < ActiveRecord::Migration
  def up
  	unless table_exists?(:deps_incidents)
	    create_table :deps_incidents do |t|
	        t.integer    :facility_id
          t.integer    :lr_id
          t.integer    :manifest_id
          t.string     :incident_type, limit: 50
          t.string     :status
          t.integer    :assigned_user_id
          t.boolean    :cof_requested, default: false
          t.datetime   :cof_requested_date
          t.datetime   :closed_date
          t.text       :closed_notes
          t.userstamps
	        t.timestamps
	    end
      unless column_exists?(:facilities, :can_record_deps_incidents)
        add_column :facilities, :can_record_deps_incidents, :boolean 
      end
	end
	CompanyPrivilege.create(name: "manage_deps", description: "Can Manage DEPS", privilege_classification: "DEPS")
  CompanyPrivilege.create(name: "can_request_cof", description: "Can Request COF", privilege_classification: "DEPS")
  CompanyPrivilege.create(name: "can_close_deps", description: "Can Close DEPS", privilege_classification: "DEPS")

  end

  def down
  	drop_table :deps_incidents if table_exists?(:deps_incidents)
    remove_column :facilities, :can_record_deps_incidents if column_exists?(:facilities ,:can_record_deps_incidents)
    CompanyPrivilege.where(name: "manage_deps", description: "Can Manage DEPS", privilege_classification: "DEPS").map(&:destroy)
    CompanyPrivilege.where(name: "can_request_cof", description: "Can Request COF", privilege_classification: "DEPS").map(&:destroy)
    CompanyPrivilege.where(name: "can_close_deps", description: "Can Close DEPS", privilege_classification: "DEPS").map(&:destroy)
  end

end
