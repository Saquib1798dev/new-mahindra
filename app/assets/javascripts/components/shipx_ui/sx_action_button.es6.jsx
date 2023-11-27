function SXActionButton(props) {
  return (
    ( props.className.includes('fa-rupee-sign') || props.className.includes('fa-dollar-sign') ) ? 
      ( <SXCurrencyActionButton {...props} /> ) : (<SXActionBasicButton {...props} /> )
  );
}

function SXActionBasicButton(props) {
  return (
    <i className={props.className} title={props.title} aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.action)} />
  );
}

function SXCurrencyActionButton(props) {
  return (
    <AuthContext.Consumer>
      {({login, privileges, company_id, country_code, currency_code}) => (
        country_code == 'IN' ? ( <SXActionBasicButton className='fa fa-rupee-sign' title={props.title} onActionButtonClick={(action)=>props.onActionButtonClick(action)} action={props.action} />)
          : (<SXActionBasicButton className='fa fa-dollar-sign' title={props.title} onActionButtonClick={(action)=>props.onActionButtonClick(action)} action={props.action} /> )
      )}
    </AuthContext.Consumer>
  )
}

function SXHoldButton(props)
{
  return (
      <i className="fa fa-lock" aria-hidden="true" title= {props.title ? props.title : props.object + " On Hold" } style={{"color": "orange"}} ></i>
    );
}
