module Rpush
  class ReflectionCollection
    class NoSuchReflectionError < StandardError; end

    # Keep registrations in existing initializers working even though the
    # current delivery backends no longer emit these reflections.
    LEGACY_REFLECTIONS = [
      :apns_feedback, :fcm_failed_to_recipient, :fcm_canonical_id,
      :ssl_certificate_will_expire, :ssl_certificate_revoked, :notification_id_will_retry
    ]

    REFLECTIONS = [
      :notification_enqueued, :notification_delivered, :notification_failed,
      :notification_will_retry, :notification_id_failed,
      :fcm_delivered_to_recipient, :fcm_invalid_device_token,
      :error, :adm_canonical_id, :adm_failed_to_recipient, :wns_invalid_channel
    ] + LEGACY_REFLECTIONS

    DEPRECATIONS = {}

    REFLECTIONS.each do |reflection|
      class_eval(<<-RUBY, __FILE__, __LINE__)
        def #{reflection}(*args, &blk)
          raise "block required" unless block_given?
          @reflections[:#{reflection}] = blk
        end
      RUBY
    end

    def initialize
      @reflections = {}
    end

    def __dispatch(reflection, *args)
      blk = @reflections[reflection]

      if blk
        blk.call(*args)

        if DEPRECATIONS.key?(reflection)
          replacement, removal_version = DEPRECATIONS[reflection]
          Rpush::Deprecation.warn("#{reflection} is deprecated and will be removed in version #{removal_version}. Use #{replacement} instead.")
        end
      elsif !REFLECTIONS.include?(reflection)
        raise NoSuchReflectionError, reflection
      end
    end
  end
end
