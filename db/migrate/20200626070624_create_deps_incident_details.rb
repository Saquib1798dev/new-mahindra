class CreateDepsIncidentDetails < ActiveRecord::Migration
  
  def up
  	unless table_exists?(:deps_incident_details)
	    create_table :deps_incident_details do |t|
          t.integer    :deps_incident_id
          t.string     :package_label
          t.boolean    :is_new_label_generated, default: false
          t.text       :notes
          t.userstamps
	      t.timestamps
	    end
	end
  end

  def down
  	drop_table :deps_incident_details if table_exists?(:deps_incident_details)
  end

end
