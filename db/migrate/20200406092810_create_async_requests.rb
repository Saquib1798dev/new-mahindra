class CreateAsyncRequests < ActiveRecord::Migration
  def change
    create_table :async_requests do |t|
      t.text :criteria
      t.string :action
      t.string :status
      t.integer :creator_company_id
      t.string :model_name

      t.timestamps
    end
  end
end
