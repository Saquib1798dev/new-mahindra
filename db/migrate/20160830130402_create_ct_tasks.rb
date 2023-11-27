class CreateCtTasks < ActiveRecord::Migration
  def change
    create_table :ct_tasks do |t|
      t.string :reference
      t.integer :task_type_id
      t.integer :service_option_id
      t.integer :customer_id
      t.string :vertical
      t.string :task_priority
      t.datetime :start_no_earlier_than
      t.integer :transporter_id
      t.integer :trackable_id
      t.string :trackable_type, limit: 10
      t.string :can_be_executed_in_shifts
      t.datetime :eta
      t.integer :group_id
      t.integer :operator_id
      t.string :status, limit: 10
      t.text :notes

      t.timestamps
    end
  end
end
