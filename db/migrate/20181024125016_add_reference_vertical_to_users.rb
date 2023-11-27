class AddReferenceVerticalToUsers < ActiveRecord::Migration
    def up
  	unless column_exists?(:users,:reference_1)
  		add_column :users, :reference_1, :string
  	end
  	unless column_exists?(:users,:vertical)
  		add_column :users, :vertical, :string
  	end
  end

  def down
  	if column_exists?(:users,:vertical)
  		remove_column :users, :vertical
  	end
  	if column_exists?(:users,:reference_1)
  		remove_column :users, :reference_1
  	end
  end
end
