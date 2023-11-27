class AddLatAndLngToCheckListResponseHeaders < ActiveRecord::Migration
  def change
    add_column :check_list_response_headers, :lat, :string
    add_column :check_list_response_headers, :lng, :string
  end
end
