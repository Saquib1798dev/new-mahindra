const PageTitle = (props) => {
   
      return (<h3>{props.title}&nbsp;</h3>);

}

const PageTitleWithBackButton =(props) =>{
	return (<div><h4>{props.title}&nbsp;
    {(props.showBackButton) ? (<i className="fa fa-reply tipsy_tag" title="Back" onClick={(e) =>  props.onBackButtonPressed(e)} style={{"color": "blue", "cursor": "pointer"}}/>) : null} </h4></div>);

}