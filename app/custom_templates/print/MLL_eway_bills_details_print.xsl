<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="manifest">
    <xsl:for-each select="sub-manifests/sub-manifest">
        <xsl:apply-templates mode="sub-manifest-for-pickup" select="."/>
        <xsl:for-each select="lr[consignment-invoice != '']">
            <xsl:sort select="number"/>
            <table  class="visible_table">
                <tr>
                    <td style="width:3%; vertical-align: middle;"><xsl:value-of select='position()'/></td>
                    <td style="width:8%; vertical-align: middle;"><xsl:value-of select='consignment-invoice/eway-bill-number'/></td>
                    <td style="width:5%; vertical-align: middle;"><xsl:value-of select='number'/></td>
                    <td style="width:10%; vertical-align: middle;"><xsl:value-of select='consignment-invoice/invoice-number'/>,<xsl:value-of select='invoice-date'/></td>
                    <td style="width:5%; vertical-align: middle;"><xsl:value-of select='consignment-invoice/invoice-value'/></td>
                    <td style="width:10%; vertical-align: middle;"><xsl:value-of select='consignee-city'/>-<xsl:value-of select='consignee-state'/>-<xsl:value-of select='consignee-pin'/></td>
                    <td style="width:8%; vertical-align: middle;"><xsl:value-of select='eway-bill-expiry-date'/></td>
                    <td style="width:8%; vertical-align: middle;"><xsl:value-of select='part-b-status'/></td>
                    <td style="width:8%; vertical-align: middle;"><xsl:value-of select='ewaybill-status'/></td>
	       </tr>
            </table>
            <xsl:if test= "position() mod 15 = 0 or position() = last()">
                <xsl:choose>
                    <xsl:when test= "../../../eway-bill-count mod 15 &lt; 5">
                      <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 15)"/>of <xsl:value-of select="ceiling(../../../eway-bill-count div 15)"/></p>
                    </xsl:when>
                    <xsl:otherwise>
                        <p style="text-align: right">Page <xsl:value-of select="round(position() div 15)"/> of <xsl:value-of select="round(../../../eway-bill-count div 15)"/></p>
                    </xsl:otherwise>
                </xsl:choose>
                <p style="page-break-before: always"/>
                <xsl:if test= "position() != last()">
                    <xsl:apply-templates mode="sub-manifest-for-pickup" select="../."/>
                </xsl:if>
            </xsl:if>
        </xsl:for-each>
    <p style="page-break-before: always"/>
    </xsl:for-each>
</xsl:template>

<xsl:template match="*" mode="sub-manifest-for-pickup" >
<table>
    <tr>
        <td colspan="4"><b>eWay Bill Details Print</b></td>
        <td style="text-align: right;">
            <xsl:if test="true">
                REPRINT
            </xsl:if>
        </td>
        <td style="text-align: right;"><b>Date : </b><xsl:value-of select='../../date'/></td>
    </tr>
    <tr>
        <td colspan="6">
            <b>Manifest :</b>
                <xsl:value-of select='display-number'/>:<xsl:value-of select='../../lane'/>
        </td>
    </tr>
    <tr>
        <td colspan="5"><b>Vehicle#:</b><xsl:value-of select='../../pickup-vehicle-number'/></td>
        <td rowspan="3" style="vertical-align: middle; border-left: 1px solid #CCC;">
            <strong><center>
            <img><xsl:attribute name="src"><xsl:value-of select='../../barcode-url'/></xsl:attribute></img><br/>
            <xsl:value-of select='../../number'/>
            </center></strong>
        </td>
    </tr>
    <tr>
        <td colspan="5" ><b>Origin :</b><xsl:value-of select='origin-code'/>, <xsl:value-of select='origin'/>(<xsl:value-of select='origin-code'/>)</td>
    </tr>
    <tr>
        <td colspan="5"><b>Destination:</b><xsl:value-of select='destination-code'/>, <xsl:value-of select='destination'/>(<xsl:value-of select='destination-code'/>)</td>
    </tr>
</table>
<table>
    <tr>
        <td style="width:20%; vertical-align: middle;"><b>No. of eWay bill :</b></td>
        <td style="vertical-align: middle;"><xsl:value-of select="../../eway-bill-count"/></td>
        <td style="vertical-align: middle;"><b>Transporter ID:</b></td>
        <td style="vertical-align: middle;"><xsl:value-of select='../../transporter-gstin'/></td>
    </tr>
</table>
<table  class="visible_table">
    <tr style="font-weight:bold;">
        <td style="width:3%; vertical-align: middle;">S.No</td>
        <td style="width:8%; vertical-align: middle;">E-WayBill No.</td>
        <td style="width:5%; vertical-align: middle;">Lr Number</td>
        <td style="width:10%; vertical-align: middle;">Document No.&amp; Date</td>
        <td style="width:5%; vertical-align: middle;">Value</td>
        <td style="width:10%; vertical-align: middle;">To</td>
        <td style="width:8%; vertical-align: middle;">Valid Till Date</td>
        <td style="width:8%; vertical-align: middle;">Part-B Status</td>
        <td style="width:8%; vertical-align: middle;">EwayBill Status</td>
   </tr>
</table>

<style>
table {
    width: 100%;
    margin: 0 0;
    border-collapse: collapse;
    border:1px solid #CCC;
}
tr {
    border:none;
}
table.visible_table{
    table-layout: fixed;
    word-wrap:break-word;
}
</style>
</xsl:template>
</xsl:stylesheet>                                                                                                                                                                                          
