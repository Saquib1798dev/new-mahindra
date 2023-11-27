class SupplementaryServiceOrderHigherComponent extends React.Component {
	constructor(props) {
    super(props);
  }
  render()
  {
  	const {view, ...props} = this.props;
  	let list_view = "list";
  	let show_view = "show";
  	let new_view = "new";
  	return (
  		<AuthProvider>
  		
  			{this.props.view == list_view ? (<SupplementaryServiceOrder {...props}/>) : null}
  			{this.props.view == show_view ? (<SupplementaryServiceOrderShow {...props}/>) : null}
  			{this.props.view == new_view ? (<SupplementaryServiceOrderForm {...props}/>): null}
  		
  		</AuthProvider>

  		);
  }

}