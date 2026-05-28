module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_identity

    def connect
      self.current_identity = find_verified_identity
    end

    private
      def find_verified_identity
        if (session = Session.find_signed(cookies.signed[:session_token]))
          session.identity
        else
          reject_unauthorized_connection
        end
      end
  end
end
