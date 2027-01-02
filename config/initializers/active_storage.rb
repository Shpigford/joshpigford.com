# The admin uploads files through its own forms, so direct uploads are off.
Rails.application.config.to_prepare do
  ActiveStorage::DirectUploadsController.prepend_before_action { head :not_found }
end
