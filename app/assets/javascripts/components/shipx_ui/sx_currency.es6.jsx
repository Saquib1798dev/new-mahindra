class SXCurrency extends React.Component {
  constructor(props) {
    super(props);
   }

  render() {
    return (
      <AuthContext.Consumer>
        {({login, privileges, company_id, country_code, currency_code}) => (
          currency_code == 'Rs.' ? ( <span className="WebRupee">Rs.</span>) : (<span >{currency_code}</span>)
        )}
      </AuthContext.Consumer>
    );
  }
}
