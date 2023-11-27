<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

  <xsl:template match="payment">
    <table>
      <tr>
        <td >
          <center><img src= "{logo-small}" width="150px" height="70px"></img></center>
        </td>
        <td>
          <center><b> RECEIPT </b></center>
        </td>
      </tr>
      <tr>
        <td style="width:200px"><b>Receipt</b></td>
        <td><xsl:value-of select="shipx-payment-reference"/></td>
      </tr>

      <tr>
        <td style="width:200px"><b>Ref</b></td>
        <td><xsl:value-of select="payment-entity-class"/>-<xsl:value-of select="payment-entity-number"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>Payor</b></td>
        <td><xsl:value-of select="payor-name"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>Payee</b></td>
        <td><xsl:value-of select="payee-name"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>Total Charge</b></td>
        <td><xsl:choose>
                    <xsl:when  test= "currency-code != 'Rs.'"><xsl:value-of  select='currency-code'/></xsl:when>
                    <xsl:otherwise>Rs </xsl:otherwise>
                  </xsl:choose> <xsl:value-of select="payment-entity-total-charge"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>Paid Charge</b></td>
        <td><xsl:choose>
                    <xsl:when  test= "currency-code != 'Rs.'"><xsl:value-of  select='currency-code'/></xsl:when>
                    <xsl:otherwise>Rs </xsl:otherwise>
                  </xsl:choose> <xsl:value-of select="amount"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>TDS</b></td>
        <td><xsl:choose>
                    <xsl:when  test= "currency-code != 'Rs.'"><xsl:value-of  select='currency-code'/></xsl:when>
                    <xsl:otherwise>Rs </xsl:otherwise>
                  </xsl:choose> <xsl:value-of select="tds-amount"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>TDS Description</b></td>
        <td><xsl:choose>
                    <xsl:when  test= "tds-description != ''"><xsl:value-of select="tds-description"/> %</xsl:when>
                    <xsl:otherwise></xsl:otherwise>
      </tr>
      <tr>
        <td style="width:200px"><b>Payment Type</b></td>
        <td><xsl:value-of select="payment-type"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>Payment Mode</b></td>
        <td><xsl:value-of select="payment-mode"/></td>
      </tr>
      <tr>
        <td style="width:200px"><b>Payment Details</b></td>
        <td><xsl:value-of select="payment-details"/></td>
      </tr>
    </table>
  </xsl:template>
</xsl:stylesheet>
