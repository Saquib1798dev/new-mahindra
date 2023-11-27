class CreateContractDistances < ActiveRecord::Migration
  def change
    create_table :contract_distances do |t|
      t.string  :name
      t.integer :contract_id
      t.float   :added_percentage
      t.integer :sequence
      t.boolean :is_checked

      t.timestamps
    end
  end
end
