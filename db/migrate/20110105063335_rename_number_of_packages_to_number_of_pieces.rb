class RenameNumberOfPackagesToNumberOfPieces < ActiveRecord::Migration
  def self.up
    remove_column :transport_orders, :number_of_packages
    add_column    :transport_orders, :number_of_pieces,  :string, :limit => 20
    add_column    :requests,         :number_of_pieces,  :string, :limit => 20

    #Request.all.map { |r|  r.save  } # => Request will be saved later in initialize permissions.
    Lr.all.map      { |lr| lr.save }
  end

  def self.down
    remove_column :requests,         :number_of_pieces
    remove_column :transport_orders, :number_of_pieces
    add_column    :transport_orders, :number_of_packages, :integer
  end
end
