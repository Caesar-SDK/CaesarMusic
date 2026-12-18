#pragma once
#include <windows.h>
#include <mmdeviceapi.h>
#include <audiopolicy.h>
#include <endpointvolume.h>
#include <wrl/client.h>
#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <thread>

namespace music {
// Reads only numeric peak values from this process's own render sessions.
// No microphone, endpoint-wide meter, WASAPI capture, or audio buffers.
class AppPeakMeter {
    using Clock=std::chrono::steady_clock;
    using Meter=Microsoft::WRL::ComPtr<IAudioMeterInformation>;
    std::atomic_bool active_{false};
    std::atomic<float> peak_{0.f};
    std::jthread worker_;
    static Meter find(DWORD owner) {
        using Microsoft::WRL::ComPtr;
        ComPtr<IMMDeviceEnumerator> enumerator;
        if(FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator),nullptr,CLSCTX_INPROC_SERVER,IID_PPV_ARGS(&enumerator))))return {};
        for(const auto role:{eMultimedia,eConsole}) {
            ComPtr<IMMDevice> device;
            if(FAILED(enumerator->GetDefaultAudioEndpoint(eRender,role,&device)))continue;
            ComPtr<IAudioSessionManager2> manager;
            if(FAILED(device->Activate(__uuidof(IAudioSessionManager2),CLSCTX_INPROC_SERVER,nullptr,reinterpret_cast<void**>(manager.GetAddressOf()))))continue;
            ComPtr<IAudioSessionEnumerator> sessions;int count=0;
            if(FAILED(manager->GetSessionEnumerator(&sessions))||FAILED(sessions->GetCount(&count)))continue;
            count=std::clamp(count,0,512);
            for(int i=0;i<count;++i){
                ComPtr<IAudioSessionControl> value;ComPtr<IAudioSessionControl2> identity;
                if(FAILED(sessions->GetSession(i,&value))||FAILED(value.As(&identity)))continue;
                DWORD pid=0;AudioSessionState state{};
                if(identity->GetProcessId(&pid)!=S_OK||owner!=pid||
                   FAILED(value->GetState(&state))||state!=AudioSessionStateActive)continue;
                Meter meter;if(SUCCEEDED(value.As(&meter)))return meter;
            }
        }
        return {};
    }
    void run(std::stop_token stop) {
        const auto hr=CoInitializeEx(nullptr,COINIT_MULTITHREADED);if(FAILED(hr))return;
        const auto owner=GetCurrentProcessId();
        {
            Meter meter;Clock::time_point retry{},expires{};float energy=0;
            while(!stop.stop_requested()){
                const auto now=Clock::now();
                float target=0;
                if(active_.load(std::memory_order_relaxed)) {
                    if(now>=retry&&(!meter||now>=expires)){
                        meter=find(owner);retry=now+std::chrono::milliseconds(500);expires=now+std::chrono::seconds(3);
                    }
                    float p=0.f;
                    if(meter&&SUCCEEDED(meter->GetPeakValue(&p))&&std::isfinite(p))
                        target=std::sqrt(std::clamp(p,0.f,1.f));
                } else if(meter) {meter.Reset();retry={};}
                energy += (target-energy)*(target>energy?.62f:.19f);
                peak_.store(energy,std::memory_order_relaxed);
                std::this_thread::sleep_for(std::chrono::milliseconds(active_.load(std::memory_order_relaxed)?33:100));
            }
        }
        CoUninitialize();
    }
public:
    AppPeakMeter():worker_([this](std::stop_token s){run(s);}){}
    void active(bool on) {active_.store(on,std::memory_order_relaxed);}
    float peak() const {return peak_.load(std::memory_order_relaxed);}
};
}

