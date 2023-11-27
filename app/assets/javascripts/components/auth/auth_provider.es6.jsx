class AuthProvider extends React.Component {
  constructor(props) {
    super(props);
    this.state = {
        login: "",
        privileges: [],
        company_id: "",
        country_code: "",
        currency_code: "",
        login_details: {}
    }
    this.requests = {
      userprofile_request: {url: "/uiapi/users/profile"}
    }
  }

  onMount(resp, hadError){
    if (!hadError) {
      response = resp.userprofile_request.response;
      this.setState({
        login: response.login,
        privileges: response.privileges,
        company_id: response.company_id,
        country_code: response.country_code,
        currency_code: response.currency_code,
        login_details: response.login_company_details
      });
    }
  }

  render() {
    return (
      <FetchAndRender requests={this.requests} onMount={(resp, hadError) => this.onMount(resp,hadError) } >
        {({responses, requestHadError}) => (
          <React.Fragment>
            {requestHadError ? (
              <h3> Unable to Process. Please contact Shipx Support </h3>
             ) : (
              <AuthContext.Provider value = {this.state} >
                {this.props.children}
              </AuthContext.Provider>
             )}
           </React.Fragment>
        )}
      </FetchAndRender>
    )
  }
}

const AuthContext = React.createContext({
  login: "",
  privileges: "",
  company_id: "",
  country_code: "",
  currency_code: "",
  login_details:{}
});

const AuthConsumer = AuthContext.Consumer;
