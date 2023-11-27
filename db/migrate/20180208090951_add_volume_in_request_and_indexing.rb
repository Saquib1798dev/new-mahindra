class AddVolumeInRequestAndIndexing < ActiveRecord::Migration
  def self.up
    CompanyPrivilege.create(:name => "create_quote", :description => "Can create Quote", privilege_classification: "Pick up Request")
    add_column :requests, :volume, :string
    add_column :requests, :volume_measure, :string, :limit => "10"
    add_column :requests, :is_service_provider_created_request, :boolean, default: false
    if (["service_provider_id", "is_booked", "is_response_for_self_request"] - 
    	   ActiveRecord::Base.connection.indexes(:responses).map(&:columns).flatten).size == 3
    	add_index :responses, ["service_provider_id", "is_booked", "is_response_for_self_request"], :name => 'idx_sp_is_booked_and_is_response_for_self_request'
    end
  end

  def self.down
    CompanyPrivilege.find_by_name("create_quote").try(:destroy)
    remove_column :requests, :volume
    remove_column :requests, :volume_measure
    remove_column :requests, :is_service_provider_created_request
  end
end
