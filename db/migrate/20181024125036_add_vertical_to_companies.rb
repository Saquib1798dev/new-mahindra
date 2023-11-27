class AddVerticalToCompanies < ActiveRecord::Migration
    def up
	  	unless column_exists?(:companies,:vertical)
	  		add_column :companies, :vertical, :string
	  	end
  	end

  def down
	  	if column_exists?(:companies,:vertical)
	  		remove_column :companies, :vertical
	  	end
	end
end
