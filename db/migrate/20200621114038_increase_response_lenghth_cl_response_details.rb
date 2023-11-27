class IncreaseResponseLenghthClResponseDetails < ActiveRecord::Migration
 def self.up
    change_column :check_list_response_details, :response, :string, :limit => 2048
  end

  def self.down
    change_column :check_list_response_details, :response, :string, :limit => 255
  end
end
