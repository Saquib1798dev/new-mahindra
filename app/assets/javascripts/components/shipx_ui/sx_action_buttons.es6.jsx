function AddActionButtons (props )  {
    
	  var Button = ReactBootstrap.Button;
	  var Row = ReactBootstrap.Row;
	  var Col = ReactBootstrap.Col;
    
  return (
    <div className="actionButtons">
    <Row className="justify-content-start" >
      {(props.showRecordEventsButton && props.showRecordEventsButton == true)? (<Col sm="auto" className="px-2"><i className="fa fa-comment fa-fw" title="Record Event" aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "record_general_event")} /></Col>): null}
     <IfAuthorized privileges={props.managePermissions} displayForNotAuthorized={DisplayForNotAuthorizedNull}>
     {(props.showChargesButton && props.showChargesButton == true) ? (<Col sm="auto" className="px-0"> <Button variant="link" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "edit_charges")}>Charges</Button></Col>):null   }
     </IfAuthorized>

     <IfAuthorized privileges={props.managePermissions} displayForNotAuthorized={DisplayForNotAuthorizedNull}> 
     {(props.showEditButton && props.showEditButton == true)? (<Col sm="auto" className="px-1"><i className="fa fa-edit fa-fw" title="Edit" aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "edit")} /></Col>): null }
     </IfAuthorized>
     
     <IfAuthorized privileges={props.deletePermissions} displayForNotAuthorized={DisplayForNotAuthorizedNull}>
     {(props.showDeleteButton && props.showDeleteButton == true) ? (<Col sm="auto" className="px-1"><i className="fa fa-times fa-fw" aria-hidden="true" title={props.deleteButtonTitle} onClick={(id) =>  props.onActionButtonClick(props.selectedRow, props.deleteButtonAction)}></i> </Col>) :(null)}
     </IfAuthorized>
     
     <IfAuthorized privileges={props.managePermissions} displayForNotAuthorized={DisplayForNotAuthorizedNull}>
     {(props.showSubscribeButton && props.showSubscribeButton == true) ? (<Col sm="auto" className="px-1"><i className="fa fa-plus-circle fa-fw" title="Subscribe" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "subscribe")} aria-hidden="true"></i></Col>):null}
     </IfAuthorized>

     <IfAuthorized privileges={props.managePermissions} displayForNotAuthorized={DisplayForNotAuthorizedNull}>
     {(props.showServiceItemsButton && props.showServiceItemsButton == true) ? (<Col sm="auto" className="px-1"> <i className="fa fa-list-alt fa-fw"  title="Service Items" aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "createServiceItems")}/></Col>):null   }
     </IfAuthorized>

     <IfAuthorized privileges={[props.managePermissions,props.viewPermissions] } displayForNotAuthorized={DisplayForNotAuthorizedNull}>
     {(props.showPrintButton && props.showPrintButton == true) ? (<Col sm="auto" className="px-1"> <i className="fa fa-print fa-fw"  title="Print" aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "print")}/></Col>):null   }
     </IfAuthorized>

     <IfAuthorized privileges={props.addHoldPermissions } displayForNotAuthorized={DisplayForNotAuthorizedNull}>
     {(props.show_hold_link && props.show_hold_link == true) ? (<Col sm="auto" className="px-1"> <i className={"fa fa-lock"}  title="Add Hold" aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "add_hold")}/></Col>):null   }
     </IfAuthorized>
     <IfAuthorized privileges={props.removeHoldPermissions } displayForNotAuthorized={DisplayForNotAuthorizedNull}>
     {(props.show_unlock_hold_link && props.show_unlock_hold_link == true) ? (<Col sm="auto" className="px-1"> <i className={"fa fa-unlock"}  title="Remove Hold" aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.selectedRow, "remove_hold")}/></Col>):null   }
     </IfAuthorized>
    </Row>
    </div>
    );
  
}


const AddItemButton = (props) => {
  var Button = ReactBootstrap.Button;
  var Glyphicon = ReactBootstrap.Glyphicon;
  return (
    <div className="mt-2">
    <span className="button"><button onClick={(e) => props.onClick(e)}>{props.buttonTitle}</button></span>
    </div>);
 
}

function AddCommonActionButtons(props)
{
  const actionButtonList = props.actionButtonList;
  var Button = ReactBootstrap.Button;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  return(
    <Row className="actionButtons">
    
    {
      actionButtonList.map((button, index)=>(<Col key={index} sm="1"><i className={button.className} title={button.title} aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.selectedRow, button.action)} /></Col>))
    }
   
    </Row>
    );
}
