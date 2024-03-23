<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="manifest">
  <xsl:for-each select="sub-manifests/sub-manifest">
    <xsl:choose>
      <xsl:when test= "lrs-count &lt;= 10">
        <xsl:apply-templates mode="sub-manifest" select="."/>
        <xsl:apply-templates mode="lr" select="lr"/> <br/>
          <table class="invisible_table">
          <tr><br/>
              <td>________________________________________________</td>
            <td  style="text-align: right">________________________________________________</td>
          </tr>
          <tr>
              <td><b>BA Supervisor Signature</b></td>
            <td  style="text-align: center"><b> MLL Allocation Supervisor Signature</b></td>
          </tr>
          <tr><td><br/></td></tr>
          <tr>
              <td>________________________________________________</td>
            <td  style="text-align: right">________________________________________________</td>
          </tr>
          <tr>
              <td><b>MLL Trailer Inspector Signature </b></td>
            <td  style="text-align: center"><b>MLL Loading Supervisor Signature</b></td>
          </tr>
           <tr><td><br/></td></tr>
          <tr>
              <td>________________________________________________</td>
            <td  style="text-align: right">________________________________________________</td>
          </tr>
          <tr>
              <td><b>MLL OTM Executive Signature</b></td>
            <td  style="text-align: center"><b> MLL E-Waybill Executive Signature</b></td>
          </tr>
           <tr><td><br/></td></tr>
          <tr>
            <td>________________________________________________</td>
          </tr>
          <tr>
            <td><b>MLL Security In charge Signature</b></td>
          </tr>
          </table><br/>
          <p style="font-size: 7pt;">
          <b>Declaration undertaking by Business Associate (BA)</b><br/>
          1) The above allocated trailer shall be loaded &amp; dispatched within 12 hrs of allocation <br/>
          2) We informed that the above trailer will be delivered by us at the destination within transit Time. <br/>
          3) We shall inform MLL in writing in 12 hours if there is any delay in delivery due to breakdown, accident etc. <br/>
          4) Allocation may please be treated as cancelled if trailer does not reach the plant within 30 min of trailer loading time &amp; loading point
        </p><br/>

                <table class="visible_table">
                <tr>
          <td  style="text-align: center;border-bottom: 1.5px solid #ffffff;"><b>Delay Instances Reasons</b></td>
        </tr>
        </table>
        <table class="visible_table">
        <tr>
          <td style="width:12%;"><b>Delay Instance 1</b></td>
           <td><b>Plant Name : &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Dealer Name:&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Delayed Days:</b><br/><b>LR date :</b>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Destination:</b>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Nos of Veh:</b><br/><b>BA Name:</b>
          </td>
        </tr>
        <tr>
          <td ><b>Delay Instance 2</b></td>
           <td><b>Plant Name : &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Dealer Name:&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Delayed Days:</b><br/><b>LR date :</b>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Destination:</b>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Nos of Veh:</b><br/><b>BA Name:</b>
          </td>
        </tr>
        <tr>
          <td ><b>Delay Instance 3</b></td>
           <td><b>Plant Name : &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
      &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Dealer Name:
                  &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Delayed Days:</b><br/><b>LR date :</b>
  &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Destination:</b>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Nos of Veh:</b><br/><b>BA Name:</b>
          </td>
        </tr>
         <tr>
          <td ><b>Delay Instance 4</b></td>
           <td><b>Plant Name : &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
      &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Dealer Name:
                  &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Delayed Days:</b><br/><b>LR date :</b>
  &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Destination:</b>
      &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                              &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Nos of Veh:</b><br/><b>BA Name:</b>
          </td>
        </tr>
        <tr>
          <td ><b>Delay Instance 5</b></td>
           <td><b>Plant Name : &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Dealer Name:
                  &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                            &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    Delayed Days:</b><br/><b>LR date :</b>
  &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Destination:</b>
      &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                            &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                    <b>&#160;Nos of Veh:</b><br/><b>BA Name:</b>
          </td>
        </tr>

</table>

      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates mode="sub-manifest" select="."/>
        <xsl:for-each select="lr">
          <xsl:sort select="number"/>
          <xsl:apply-templates mode="lr" select="."/>
          <xsl:if test= "position() mod 10 = 0 or position() = last()">
            <xsl:choose>
              <xsl:when test= "../lrs-count mod 10 &lt; 5">
                        <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 10)"/>of <xsl:value-of select="ceiling(../lrs-count div 10)"/></p>
                      </xsl:when>
              <xsl:otherwise>
                <p style="text-align: right">Page <xsl:value-of select="round(position() div 10)"/> of <xsl:value-of select="round(../lrs-count div 10)"/></p>
              </xsl:otherwise>
            </xsl:choose>
            <xsl:if test= "position() = last() and ../../dispatch-event-description != ''">
              <p> Notes : <xsl:value-of select="../../dispatch-event-description"/></p>
            </xsl:if>
            <p style="page-break-before: always"/>
            <xsl:if test= "position() != last()">
              <xsl:apply-templates mode="sub-manifest" select="../."/>
            </xsl:if>
          </xsl:if>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  <p style="page-break-before: always"/>
  </xsl:for-each>
</xsl:template>

<xsl:template match="*" mode="sub-manifest" >
<table>
  <tr>
    <td colspan="3" style="border-bottom: 1.5px solid #666666;"><b>PICK LIST PRINT</b></td>
    <td style="text-align: right; border-bottom: 1.5px solid #666666;">
      <xsl:if test="true">
        REPRINT
      </xsl:if>
    </td>
    <td style="text-align: right; border-bottom: 1.5px solid #666666;"><b>Date : </b><xsl:value-of select='../../date'/></td>
  </tr>
  <tr>
    <td style="width:10%; border-bottom: 1.5px solid #666666;"><b>Manifest :</b></td>
    <td colspan="3" style="border-bottom: 1.5px solid #666666;">
      <xsl:value-of select='display-number'/>:<xsl:value-of select='../../lane'/>
    </td>
    <td rowspan="3" style="vertical-align: middle; border-left: 1.5px solid #666666;">
      <strong><center>
              <img style="width:190px; height:50px;"><xsl:attribute name="src"><xsl:value-of select='../../barcode-url'/></xsl:attribute></img><br/>
                 <p style="font-size: 12pt;"><xsl:value-of select='../../number'/></p>
          </center></strong>
      </td>
  </tr>
  <tr>
    <td><b>Status :</b></td>
    <td><xsl:value-of select='../../dispatch-event-status'/></td>
    <td><b>Manifest Date :</b></td>
    <td style="width:17%;"><xsl:value-of select='../../manifest-date'/></td>
  </tr>
</table>
<div class="clear"></div>
<table>
    <tr>
      <td><b>Driver Name :</b></td>
      <td><xsl:value-of select='../../driver-name'/></td>
      <td><b>Driver Number :</b></td>
      <td><xsl:value-of select='../../driver-mobile-number'/></td>
      <td style="font-size:9pt;"><b>Vehicle# :</b></td>
      <td style="font-size:9pt;"><xsl:value-of select='../../pickup-vehicle-number'/></td>
    </tr>
</table>
  <div class="clear"></div>
  <table class="visible_table">
   <tr>
    <td style="width:15%;" colspan="1" ><b>Total# of Consignments: </b></td>
    <td style="width:20%;"><xsl:value-of select='lrs-count'/></td>
    <td style="width:6%;" colspan="1"><b>Total Unit: </b></td>
      <td style="width:25%;"><xsl:value-of select='lrs-total-items'/></td>
  </tr>
    <tr>
      <td style="width:15%;" colspan="1" ><b>Consignor: </b></td>
    <td style="width:20%;"><xsl:value-of select='lr/consignor-company-code'/></td>
    <td style="width:12%;"><b>BA Name:</b></td>
    <td style="width:30%;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
  </tr>
  <tr>
      <td  style="width:30%; border-bottom: 1.5px solid #ffffff;" colspan="1" ><b>Total delay instances: </b></td>
    <td style="width:30%; border-bottom: 1.5px solid #ffffff;"></td>
    <td style="width:30%; border-bottom: 1.5px solid #ffffff;"></td>
    <td style="width:30%; border-bottom: 1.5px solid #ffffff;"></td>
    </tr>
  </table>

  <table class="visible_table">
    <tr>
      <td style="border-bottom: 1.5px solid #ffffff; width:28px; font-size:10pt;"><b>VIN no</b></td>
      <td style="border-bottom: 1.5px solid #ffffff; width:28px;"><b>Invoice no</b></td>
      <td style="border-bottom: 1.5px solid #ffffff; width:30px;"><b>Invoice date </b></td>
      <td style="border-bottom: 1.5px solid #ffffff; width:70px;"><b>Model </b></td>
      <td style="border-bottom: 1.5px solid #ffffff; width:80px;"><b>Dealer Name </b></td>
      <td style="border-bottom: 1.5px solid #ffffff; width:35px;"><b>City </b></td>
  </tr>
  </table>
<style>

table {
  width: 100%;
  margin: 0 0;
  border-collapse: collapse;
    border:1.5px solid #666666;
    font-size: 7.8pt;
}
tr {
    border:none;
}
table.visible_table tr {
    border-left: solid 1.5px #666666;
    border-right: solid 1.5px #666666;
    border-top: solid 1.5px #666666;
    border-bottom: solid 1.5px #666666;
}
table.visible_table td {
    border-left: solid 1.5px #666666;
    border-right: solid 1.5px #666666;
    border-top: solid 1.5px #666666;
    border-bottom: solid 1.5px #666666;
}
table.visible_table th {
    border-left: solid 1.5px #666666;
    border-right: solid 1.5px #666666;
    border-top: solid 1.5px #666666;
    border-bottom: solid 1.5px #666666;
}
table.visible_table{
    table-layout: fixed;
    word-wrap:break-word;
}

</style>

</xsl:template>

<xsl:template match="*" mode="lr">
 <table class="visible_table">
 <xsl:for-each select="lr-content">
 <tr>
  <!--<td style="width:35px"><xsl:value-of select='inventory-reference'/></td> -->
  <td style="width:28px; font-size:10pt;"><b><xsl:value-of select="substring(inventory-reference, string-length(inventory-reference) - 7)"/></b></td>
  <td style="width:28px"><xsl:value-of select='delivery-order-number'/></td>
  <td style="width:30px"><xsl:value-of select='invoice-date'/></td>
  <td style="width:70px"><xsl:value-of select='product-name'/></td>
  <td style="width:80px"><xsl:value-of select='../consignee-facility-name'/></td>
  <td style="width:35px"><xsl:value-of select='../consignee-city'/></td>
 </tr>
</xsl:for-each>
</table>
</xsl:template>
</xsl:stylesheet>
