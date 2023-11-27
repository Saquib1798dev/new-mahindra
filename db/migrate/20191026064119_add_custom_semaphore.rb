class AddCustomSemaphore < ActiveRecord::Migration
  def up
    unless table_exists?(:custom_semaphores)
    	create_table :custom_semaphores do |t|
        t.string  :sem_type, null: false
        t.string  :sem_key, null: false
      end
      add_index  :custom_semaphores, [:sem_type, :sem_key], unique: true
    end
  end

  def down
    drop_table(:custom_semaphores) if table_exists?(:custom_semaphores)
  end
end
