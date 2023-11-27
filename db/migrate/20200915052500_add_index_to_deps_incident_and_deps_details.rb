class AddIndexToDepsIncidentAndDepsDetails < ActiveRecord::Migration
  def up
	  add_index "deps_incidents", ["assigned_user_id"], :name => "index_deps_incidents_on_assigned_user_id" unless index_exists?(:deps_incidents, :assigned_user_id)
	  add_index "deps_incidents", ["facility_id"], :name => "index_deps_incidents_on_facility_id" unless index_exists?(:deps_incidents, :facility_id)
	  add_index "deps_incidents", ["lr_id"], :name => "index_deps_incidents_on_lr_id" unless index_exists?(:deps_incidents, :lr_id)
	  add_index "deps_incidents", ["manifest_id"], :name => "index_deps_incidents_on_manifest_id" unless index_exists?(:deps_incidents, :manifest_id)
	  add_index "deps_incidents", ["status"], :name => "index_deps_incidents_on_status"  unless index_exists?(:deps_incidents, :status)
	  
	  add_index "deps_incident_details", ["deps_incident_id"], :name => "index_deps_incident_details_on_deps_incident_id" unless index_exists?(:deps_incident_details, :deps_incident_id)
	  add_index "deps_incident_details", ["package_label"], :name => "index_deps_incident_details_on_package_label" unless index_exists?(:deps_incident_details, :package_label)
 end

  def down
	  remove_index "deps_incidents", ["assigned_user_id"] if index_exists?(:deps_incidents, :assigned_user_id)
	  remove_index "deps_incidents", ["facility_id"] if index_exists?(:deps_incidents, :facility_id)
	  remove_index "deps_incidents", ["lr_id"] if index_exists?(:deps_incidents, :lr_id)
	  remove_index "deps_incidents", ["manifest_id"] if index_exists?(:deps_incidents, :manifest_id)
	  remove_index "deps_incidents", ["status"] if index_exists?(:deps_incidents, :status)
  	 
  	  remove_index "deps_incident_details", ["deps_incident_id"] if index_exists?(:deps_incident_details, :deps_incident_id)
	  remove_index "deps_incident_details", ["package_label"] if index_exists?(:deps_incident_details, :package_label)

  end
end
