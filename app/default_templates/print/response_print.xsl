<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="xml" indent="yes" omit-xml-declaration="yes"/>

  <xsl:template match="*">
    <table class="visible_table">
      <tr><td>
        <xsl:value-of select="local-name()"/>
        </td>
        <td>
          <xsl:apply-templates/>
        </td>
      </tr>
    </table>
  </xsl:template>

  <xsl:template match="text()[normalize-space(.)]">
    <xsl:value-of select="concat('', .)"/>
  </xsl:template>
</xsl:stylesheet>