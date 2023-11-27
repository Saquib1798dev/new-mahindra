class CustomSemaphore < ActiveRecord::Base
end

# == Schema Information
#
# Table name: custom_semaphores
#
#  id       :integer          not null, primary key
#  sem_type :string(255)      not null
#  sem_key  :string(255)      not null
#
# Indexes
#
#  index_custom_semaphores_on_sem_type_and_sem_key  (sem_type,sem_key) UNIQUE
#
