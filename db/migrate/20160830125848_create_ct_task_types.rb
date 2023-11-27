class CreateCtTaskTypes < ActiveRecord::Migration
  def change
    create_table :ct_task_types do |t|
      t.integer :company_id
      t.string :name
      t.integer :sam
      t.boolean :is_manual
      t.boolean :is_bulk
      t.string :module_method_name

      t.timestamps
    end
  end
end
