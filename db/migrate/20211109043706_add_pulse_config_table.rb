class AddPulseConfigTable < ActiveRecord::Migration
  def up
    create_table :pulse_configs do |t|
      t.string     :name
      t.integer    :company_id
      t.integer    :metabase_id
      t.string     :locked_parameters
      t.string     :unlocked_parameters
      t.string     :pulse_type
      t.text       :base_criteria_json
      t.boolean    :is_active, default: true
      t.userstamps
      t.timestamps
    end
  end

  def down
    if table_exists?(:pulse_configs)
      drop_table :pulse_configs
    end
  end
end
