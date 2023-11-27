class TimestampUserstampsMissingForServiceOrder < ActiveRecord::Migration
  def up
    change_table(:supplementary_service_orders) do |t|
      t.userstamps unless t.column_exists?(:creator_id)
      t.timestamps unless t.column_exists?(:created_at)
    end 
    change_table(:supplementary_service_order_lines) do |t|
      t.userstamps unless t.column_exists?(:creator_id)
      t.timestamps unless t.column_exists?(:created_at)
    end 
  end

  def down
    change_table(:supplementary_service_orders) do |t|
      t.remove [:created_at, :updated_at] if t.column_exists?(:created_at)
      t.remove [:creator_id, :updater_id] if t.column_exists?(:creator_id)
    end
    change_table(:supplementary_service_order_lines) do |t|
      t.remove [:created_at, :updated_at] if t.column_exists?(:created_at)
      t.remove [:creator_id, :updater_id] if t.column_exists?(:creator_id)
    end
  end
end
