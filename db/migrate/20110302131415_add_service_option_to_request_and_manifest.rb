class AddServiceOptionToRequestAndManifest < ActiveRecord::Migration
  def self.up
    add_column :requests, :service_option_id, :integer
    add_column :manifests, :service_option_id, :integer
    execute "INSERT into provided_service_options (provided_service_id, service_option_id, created_at, updated_at) (select ps.id, so.id, current_timestamp, current_timestamp from provided_services ps, service_options so where so.service_id = ps.service_id and so.name = 'Normal' and not exists (select * from provided_service_options pso where pso.provided_service_id = ps.id))"
  end

  def self.down
    remove_column :requests, :service_option_id
    remove_column :manifests, :service_option_id
  end
end
