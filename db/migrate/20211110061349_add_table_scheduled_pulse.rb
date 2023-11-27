class AddTableScheduledPulse < ActiveRecord::Migration
  def up
    create_table :scheduled_pulses do |t|
      t.string     :name
      t.integer    :pulse_config_id
      t.string     :periodicity
      t.string     :recepients
      t.text       :saved_criteria_json
      t.boolean    :is_active
      t.userstamps
      t.timestamps
    end
  end

  def down
    if table_exists?(:scheduled_pulses)
      drop_table :scheduled_pulses
    end
  end
end
