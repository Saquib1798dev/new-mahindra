class AddColumnsRequestTypeAndSystemRequestType < ActiveRecord::Migration
  def up
  	unless column_exists?(:requests,:pickup_request_type)
  		add_column :requests,:pickup_request_type,:string
  	end
  	unless column_exists?(:requests,:system_request_type)
  		add_column :requests,:system_request_type,:string
  	end
  end

  def down
  	if column_exists?(:requests,:pickup_request_type)
  		remove_column :requests,:pickup_request_type
  	end
  	if column_exists?(:requests,:system_request_type)
  		remove_column :requests,:system_request_type
  	end
  end
end
