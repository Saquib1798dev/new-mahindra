class CreateDefaultHolds < ActiveRecord::Migration
  def change
    create_table :default_holds do |t|
      t.integer :company_id
      t.integer :hold_type_id

      t.timestamps
    end
  end
end
