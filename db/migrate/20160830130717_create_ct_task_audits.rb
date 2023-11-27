class CreateCtTaskAudits < ActiveRecord::Migration
  def change
    create_table :ct_task_audits do |t|
      t.integer :task_id
      t.string :event
      t.string :activity
      t.integer :user_id

      t.timestamps
    end
  end
end
