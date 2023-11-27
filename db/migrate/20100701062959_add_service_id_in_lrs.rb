class AddServiceIdInLrs < ActiveRecord::Migration
  def self.up
    rename_column :transport_orders, :service, :service_name
    add_column    :transport_orders, :service_id, :integer

    Lr.transaction do
      Lr.all.each do |lr|
        if lr.service_name.present?
          service_id = lr.service_name == Service.ftl_service_name ? Service.ftl_service.try(:id) : Service.partial_load_service.try(:id)
          if service_id.present?
            lr.update_attribute(:service_id, service_id)
          end
        end
      end
    end
  end

  def self.down
    remove_column :transport_orders, :service_id
    rename_column :transport_orders, :service_name, :service
  end
end
