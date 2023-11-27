class AddIndicesOnVariousModels < ActiveRecord::Migration
  def self.up
    add_index :coordinates, :id
    add_index :coordinate_pairs, :service_provider_id
    add_index :lane_services, :lane_id
    add_index :lr_contents, :lr_id
    add_index :manifest_stops, :manifest_id

    add_index :message_details, [:messageable_id, :messageable_type]
    add_index :message_details, :sent_message_id
    add_index :received_messages, :message_detail_id

    add_index :rating_rules, :lane_service_id
    add_index :rating_rules, :contract_id

    add_index :vehicle_weight_records, :transport_order_id
  end

  def self.down
    remove_index :vehicle_weight_records, :transport_order_id
    remove_index :rating_rules, :contract_id
    remove_index :rating_rules, :lane_service_id
    remove_index :received_messages, :message_detail_id
    remove_index :message_details, :sent_message_id
    remove_index :message_details, [:messageable_id, :messageable_type]
    remove_index :manifest_stops, :manifest_id
    remove_index :lr_contents, :lr_id
    remove_index :lane_services, :lane_id
    remove_index :coordinate_pairs, :service_provider_id
    remove_index :coordinates, :id
  end
end
