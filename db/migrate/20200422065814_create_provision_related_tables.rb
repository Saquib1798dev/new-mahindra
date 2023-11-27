class CreateProvisionRelatedTables < ActiveRecord::Migration
  def up
  	unless column_exists?(:companies, :provision_cycle_period)
    	add_column :companies, :provision_cycle_period, :string
    end

    unless column_exists?(:companies, :provision_cycle_starting_date)
    	add_column :companies, :provision_cycle_starting_date, :integer
    end

  	unless ActiveRecord::Base.connection.table_exists? :provision_periods
	  	create_table :provision_periods do |t|
	      t.column :start_date, 					:datetime
	      t.column :end_date,   					:datetime
        t.column :company_id,           :integer
        t.column :active,               :boolean, default: true
	      t.column :status,         			:string, :limit => 60
	      t.timestamps
	      t.userstamps
	    end
	    add_index :provision_periods, [:start_date, :end_date, :company_id], name: :company_and_periods
	  end

  	unless ActiveRecord::Base.connection.table_exists? :provision_headers
	  	create_table :provision_headers do |t|
        t.column :type,                 :string, :limit => 60
	  		t.column :provision_period_id,  :integer
        t.column :status,               :string, :limit => 60
	      t.column :submitted_at,   			:datetime
	      t.column :submitted_by,   			:integer
	      t.timestamps
	      t.userstamps
	    end
	    add_index :provision_headers, [:type, :provision_period_id]
	    add_index :provision_headers, :status
	  end

	  unless ActiveRecord::Base.connection.table_exists? :batch_headers
	  	create_table :batch_headers do |t|
        t.column :type,                 :string, :limit => 60
	      t.column :batch_id,  						:string, :limit => 60
	      t.column :provision_header_id,  :integer
	      t.column :status,         			:string, :limit => 60
        t.column :submitted_at,         :datetime
	      t.column :completed_at,	  			:datetime
	      t.timestamps
	    end
      add_index :batch_headers, :batch_id
	    add_index :batch_headers, [:type, :provision_header_id]
	  end

	  unless ActiveRecord::Base.connection.table_exists? :provision_details
	  	create_table :provision_details do |t|
        t.column :type,                     :string, :limit => 60
	      t.column :status,		  						 	:string, :limit => 30
	      t.column :provision_header_id,   		:integer
	      t.column :transport_order_id,    		:integer
	      t.column :total_freight_revenue, 		:decimal, :precision => 12, :scale => 3
	      t.column :total_other_revenue, 	 		:decimal, :precision => 12, :scale => 3
	      t.column :total_revenue, 	 			 		:decimal, :precision => 12, :scale => 3
	      t.column :total_freight_cost,		 		:decimal, :precision => 12, :scale => 3
	      t.column :total_other_cost,			 		:decimal, :precision => 12, :scale => 3
	      t.column :total_cost,			 			 		:decimal, :precision => 12, :scale => 3
	      t.column :revenue_batch_id,         :integer
	      t.column :cost_batch_id,            :integer
	      t.column :expected_provision_date,	:datetime
	      t.column :provision_date,	  		 		:datetime
	      t.timestamps
	    end
	    add_index :provision_details, :provision_header_id
	    add_index :provision_details, :transport_order_id
	    add_index :provision_details, [:revenue_batch_id, :cost_batch_id]
	  end
  end

  def down
  	remove_column :companies, :provision_cycle_period if column_exists?(:companies, :provision_cycle_period)
  	remove_column :companies, :provision_cycle_starting_date if column_exists?(:companies, :provision_cycle_starting_date)
  	drop_table :provision_headers if ActiveRecord::Base.connection.table_exists? :provision_headers
  	drop_table :batch_headers if ActiveRecord::Base.connection.table_exists? :batch_headers
  	drop_table :provision_details if ActiveRecord::Base.connection.table_exists? :provision_details
  end
end
