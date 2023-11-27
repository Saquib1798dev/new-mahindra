class IfAuthorized extends React.Component {
  constructor(props) {
    super(props);
  }

  render() {
    return (
      <AuthContext.Consumer>
        {({login, privileges, company_id}) => (
          <AuthConsumerPropChildren children={this.props.children} privileges={privileges} privileges_to_check={this.props.privileges} displayForNotAuthorized={this.props.displayForNotAuthorized}/>
        )}
      </AuthContext.Consumer>
    );
  }
}

const AuthConsumerPropChildren = (props) => {
  const DisplayForNotAuth = props.displayForNotAuthorized;
  return (
    <React.Fragment>
      {(props.privileges_to_check instanceof Array  &&
        props.privileges_to_check.some(priv => props.privileges.includes(priv))) ||
          (typeof props.privileges_to_check == "string" &&
            props.privileges.includes(props.privileges_to_check)) ? (
        props.children 
      ) : (
        <DisplayForNotAuth />
      )}
    </React.Fragment>
  );
}
