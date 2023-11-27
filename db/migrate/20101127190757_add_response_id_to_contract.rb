class AddResponseIdToContract < ActiveRecord::Migration
  def self.up
    add_column :contracts , :response_id , :integer 
  end

  def self.down
    remove_column :contracts , :response_id
  end
end
