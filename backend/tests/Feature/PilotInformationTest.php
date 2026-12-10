<?php

namespace Tests\Feature;

use Tests\TestCase;

class PilotInformationTest extends TestCase
{
    public function test_visitor_can_read_terms_before_registering(): void
    {
        config(['app.publisher' => null, 'app.privacy_email' => null]);
        $this->get('/informations')->assertOk()->assertSee('Version de recette')
            ->assertSee('votre position')->assertSee('Conditions de contribution');
    }

    public function test_confirmed_operator_contact_is_public(): void
    {
        config(['app.publisher' => 'Éditeur test', 'app.privacy_email' => 'contact@example.org']);
        $this->get('/informations')->assertOk()->assertSee('Éditeur test')
            ->assertSee('mailto:contact@example.org')->assertDontSee('Version de recette');
    }
}
